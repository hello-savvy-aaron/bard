# Post-Mortem: CI Anomaly — Build #12044 (2h13m Outlier)

---

## Executive Summary

Travis's hypothesis was **partially correct** on the cancellation mechanism but **wrong about the root cause**. The 2h13m anomaly on Build #12044 was not caused by Raghava's Salesforce code — it was caused by a **CI infrastructure failure during a manual re-run**, compounded by a bug in the test retry logic. The production workflow also has a missing concurrency guard that should be addressed.

---

## Findings

### Finding 1 — `production.yml` Has No Concurrency Group 🔴

Travis's assumption was wrong. The "Build & Deploy" workflow (`production.yml`) has no `concurrency:` block at all.

| Workflow | Has `concurrency:`? | `cancel-in-progress`? |
|---|---|---|
| `build.yml` (PRs) | ✅ Yes | ✅ `true` |
| `staging.yml` (Dev deploy) | ✅ Yes | ✅ `true` |
| `production.yml` (Build & Deploy) | ❌ No | N/A |

The cascading cancellations Travis observed (`#12045 → #12046 → #12047`) are driven by an implicit mechanism — likely GitHub's repository-level **"Auto-cancel in-progress workflow runs"** setting — not by any workflow-level concurrency group.

**Impact:** Without an explicit concurrency group, re-runs of old builds (like #12044 attempt 2) are not cancelled by newer pushes. This is exactly why #12044's 2h+ re-run completed while #12045–12047 were cancelled — the re-run held its slot while new pushes kept cancelling each other.

---

### Finding 2 — What Actually Failed (Not Salesforce)

#### Timeline Reconstruction

| Time (UTC) | Event |
|---|---|
| 14:10 | #12043 starts |
| 14:15 | #12044 attempt 1 starts (SHA `0f72ba1`), #12043 gets cancelled |
| 14:18–14:23 | Attempt 1: `gengine-specs (4,2)` fails, `ruby-specs (2,10)` fails |
| 14:25 | Attempt 1 cancelled (`conclusion: cancelled`) |
| 14:26 | #12044 attempt 2 begins (manually triggered — auto-rerun requires `failure`, got `cancelled`) |
| 14:26–16:40 | Attempt 2 runs for 2h 14m |
| 15:36–16:30 | #12045, #12046, #12047 each start and get cancelled by next push |
| 16:30 | #12048 starts, succeeds normally in ~21 min |

#### Failure Pattern in Attempt 2

9 of 10 `ruby-spec` nodes (all except node 2) show this identical pattern:

```
Step: "Run Specs"          → conclusion: success  (masked by continue-on-error: true)
Step: "Retry failed specs" → conclusion: success  (masked by continue-on-error: true)
Step: "Notify failure"     → conclusion: FAILURE  ← this killed the build
```

The `Notify failure` step fires on this condition (line 223 of `ruby-specs.yml`):

```yaml
if: steps.ruby-specs.outputs.spec_exit_code == 2 ||
    (steps.ruby-specs.outcome != 'success' && steps.retry-failed-specs.outcome != 'success')
```

Since `Run Specs` and `Retry failed specs` both have `continue-on-error: true`, their `outcome` is always `'success'`. So the second condition is `FALSE`. The trigger is `spec_exit_code == 2`.

**Exit code 2** from `parallel_test --highest-exit-status` means a test process itself crashed or hit an infrastructure error — this is **not** a normal test failure (which would be exit code 1).

---

### Finding 3 — Why 2 Hours?

Each failed node ran from ~14:26 to ~16:30–16:40 — approximately 2 hours each. This is a 6–12× outlier vs. normal:

| Build | Duration | Status |
|---|---|---|
| #12040 | 11 min | ✅ Success |
| #12041 | 11 min | ✅ Success |
| #12042 | 11 min | ✅ Success |
| #12044 (attempt 2) | 2h 14m | ❌ Failure |
| #12048 | 21 min | ✅ Success |

The 2h duration is likely caused by attempt 2's retry behavior:

- **Distributed queue is disabled on retries:** `CI_EXAMPLE_QUEUE_ENABLED: ${{ github.run_attempt == 1 && '1' || '0' }}` — on attempt 2, this is `'0'`
- **Previous attempt artifacts may be partial:** Attempt 1 was cancelled after ~10 min; most nodes hadn't uploaded artifacts yet
- **Without the queue**, each node falls back to `--only-group` allocation, potentially re-running its full spec slice from scratch
- **Exit code 2 suggests infrastructure pressure** — 10 nodes × 4 CPUs = 40 parallel processes competing for resources, possibly exhausting runner memory or hitting database connection limits

---

### Finding 4 — Raghava's Code Is Not the Problem ✅

The commit (`336d3f127a`) adds:

- 4 domain classes in `app/domain/teams/onboarding/`
- 4 spec files with properly stubbed Salesforce calls (using `instance_double`, `allow/receive`)
- No real Salesforce API calls in tests
- No modifications to CI config, `Gemfile`, or infrastructure

Furthermore, Build #12037 (same day, same author, similar Salesforce code) deployed successfully in ~15 minutes. **The code is fine.**

---

### Finding 5 — `re-run-workflow.yml` Did NOT Trigger Attempt 2

```yaml
# re-run-workflow.yml
if: ${{ github.event.workflow_run.conclusion == 'failure' && github.event.workflow_run.run_attempt < 2 }}
```

Attempt 1 concluded as `'cancelled'`, not `'failure'`. Someone manually triggered the re-run — likely Raghava or a teammate seeing the cancellation and clicking "Re-run failed jobs."

---

## Recommendations

### 🔴 P1 — Add Concurrency Group to `production.yml`

```yaml
# production.yml — add after line 5
concurrency:
  group: 'production-deploy'
  cancel-in-progress: true
```

This prevents old re-runs from consuming CI resources when newer commits have already been pushed. It's the single most impactful change.

---

### 🔴 P2 — Add `timeout-minutes` to Ruby Spec Jobs

There are **zero** `timeout-minutes` settings across all workflow files. GitHub's default is 360 minutes (6 hours). A hung job could block CI for 6 hours.

```yaml
# ruby-specs.yml, system-specs.yml
jobs:
  ruby-specs:
    runs-on: ...
    timeout-minutes: 30  # Add this
```

---

### 🟡 P3 — Fix the Notify Failure Logic Bug

The current condition has a subtle issue: `spec_exit_code == 2` fires the failure notification even when the retry step succeeded. If the infra issue was transient and the retry actually passed, the build still fails.

```yaml
- name: Notify failure
  if: |
    steps.ruby-specs.outputs.spec_exit_code == 2 ||
    (steps.ruby-specs.outcome != 'success' && steps.retry-failed-specs.outcome != 'success')
```

The `spec_exit_code == 2` check should be gated on whether the retry also failed, or at minimum distinguished from `spec_exit_code == 1` (normal test failures that were retried successfully).

---

### 🟡 P4 — Fix `re-run-workflow.yml` to Handle Cancellations

Currently only retries on `conclusion == 'failure'`. If some jobs failed before cancellation (as happened here), the run shows as `cancelled` but had real failures. Consider:

```yaml
if: ${{ (github.event.workflow_run.conclusion == 'failure' || github.event.workflow_run.conclusion == 'cancelled') && github.event.workflow_run.run_attempt < 2 }}
```

> ⚠️ **Caution:** This needs care — you probably don't want to automatically re-run intentionally cancelled builds.

---

### ℹ️ Informational — Educate Team on Re-run Risks

Manual re-runs of cancelled production builds are risky because:

1. The distributed test queue is disabled on attempt 2+
2. Previous attempt artifacts may be incomplete
3. There's no concurrency guard to cancel the re-run when newer code lands

If a production build gets cancelled, the **safer path** is to wait for the next push or trigger a new run — rather than re-running the old one.
