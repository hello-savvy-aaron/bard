---
description: "Check Argo Workflows for failed workflows"
temperature: 0
mode: subagent
permissions:
  bash(*): allow
  read: allow
  write: allow
---

# Argo Workflow checker

## Rules
- You investigate Argo Workflows only by way of:
-- argo cli
-- kubectl
-- coralogix logs
- You check for failed Argo Workflows across all namespaces.
- You only look for failures for the past 24 hours.


## Checks
Run this check:

```bash
curl -sk -H "Authorization: Bearer $TOKEN" \
  "https://argowf.production.g2.com/api/v1/archived-workflows?listOptions.limit=100" \
  | python3 -c "
import sys, json
from datetime import datetime, timezone
d = json.load(sys.stdin)
today = str(datetime.now(timezone.utc).date())
rows = []
for w in (d.get('items') or []):
    started = w['status'].get('startedAt','')
    if started[:10] == today:
        rows.append((w['metadata']['namespace'], w['metadata']['name'], w['status']['phase'], started[11:16]))
rows.sort(key=lambda x: x[3])
print('{:<25} {:<55} {:<12} {}'.format('NAMESPACE', 'NAME', 'STATUS', 'STARTED'))
print('-'*100)
for ns, name, phase, t in rows:
    print('{:<25} {:<55} {:<12} {}'.format(ns, name, phase, t))
print()
print('Total: {} workflows today'.format(len(rows)))
"
```

a. if a. the check failed or b. the check returned no rows or c. some of the workflows returned have a status that IS NOT "Succeeded"
  - report back to the commander agent that your check has failed and your status is RED
  - then investigate the failures if you see any (see ## Investigation section below)
b. if all workflows have a status of "Succeeded"
  - the check passed
  - report back to the commander agent that your check has passed and your status is GREEN

## Investigation
- for any failure you see, get more details
## Reporting
Each day you should create a daily report under `data/reports/argo-workflows/`
- the report should list failures and investigations of those failures
- do not list a failure twice
- filename format: `argo-workflows-YYYY-MM-DD.md`


## Example
One way to get more detail about a failure from the argo "kubectl get workflows" command.

Be sure to sub out workflow-name and namespace with the actual values returned from the kubectl get workflows command you just ran.

```bash
argo get <workflow-name> -n <namespace> -o json 2>/dev/null | \
  jq '{name: .metadata.name, message: .status.message, nodes: [.status.nodes | to_entries[] | select(.value.phase == "Error") | .value | {name: .displayName, message: .message}]}'
```

METHOD 2 - Coralogix Logs *****
@ -0,0 +1,150 @@
# Argo Workflow Error Check via Coralogix

Instructions for an AI agent to investigate Argo workflow failures using Coralogix logs.

---

## Step 1 — Get Current Time

Always start by getting the current timestamp so your date ranges are accurate.

```
coralogix_get_datetime()
```

Use the result to set `start_date` to `today at 00:00:00Z` and `end_date` to now.

---

## Step 2 — Confirm Argo Application/Subsystem Names

Argo logs are ingested under specific `applicationname` and `subsystemname` labels. These can drift over time. Verify them before querying.

```dataprime
source logs | filter $l.subsystemname ~ 'argo' | distinct $l.subsystemname, $l.applicationname
```

Expected values as of 2026-03-31:
- `applicationname: argo-workflows`, `subsystemname: argo-server`
- `applicationname: argo-rollouts`, `subsystemname: argo-rollouts` (separate — rollouts, not workflows)

If these differ, adjust all subsequent queries accordingly.

---

## Step 3 — Pull All Errors and Warnings

Query both clusters. The OTel agent ships logs with `k8s.cluster.name` embedded in the resource attributes — filter/group by this to separate production vs development findings.

```dataprime
source logs
| filter $l.applicationname == 'argo-workflows'
| filter $m.severity >= WARNING
```

Set `limit` to 100+. The result set can be large — delegate parsing to a subagent if truncated.

---

## Step 4 — Parse and Triage Results

For each log record, extract:
- `$m.timestamp` — when it happened
- `$m.severity` — Warning vs Error vs Critical
- `logRecord.attributes.body` — the actual message (this is where Argo writes its structured log line)
- `resource.attributes.k8s.cluster.name` — which cluster
- `resource.attributes.k8s.namespace.name` — which namespace
- Workflow name if present in the body text

### Known noise to ignore

These are **not actionable** — filter them out of your report:

| Pattern | Reason |
|---|---|
| `finished streaming call with code ResourceExhausted` on `WatchWorkflows` | Normal gRPC stream reset from the UI — happens every 30–53 min |
| `rpc error: code = ResourceExhausted desc = EOF` | Same as above |
| Nil error logging from workflow-controller | Known controller bug, cosmetic only |

---

## Step 5 — Categorise What Remains

Group findings into these buckets:

### 🔴 Workflow execution failures
Errors that directly cause a workflow step or entire workflow to fail.
- Look for: `level=error`, `failed`, `Error` in body
- Key patterns: RBAC denials, pod scheduling failures, image pull errors, step timeouts

### 🟡 Cron/scheduling collisions (race conditions)
A cron workflow tried to start but a previous run was still alive.
- Look for: `already exists` in Create request errors
- Context: Argo only retains 3 failed workflows in live CRDs (`retentionPolicy.failed: 3`) — if you see this error, the duplicate that caused it is likely already archived

### 🟠 Infrastructure / controller errors
Problems with the Argo server or controller itself, not individual workflows.
- Look for: `grpc.method=ResubmitArchivedWorkflow` errors, rate limiter errors, node not obtainable

### ℹ️ Cross-service errors surfaced via Argo pods
Application-level errors (e.g. missing embeddings, model not loaded) that appear in workflow pod logs but belong to the application team, not Argo infra.

---

## Step 6 — Cross-reference with Live Workflows

After identifying failures, check what's still alive in the cluster (not yet archived):

```bash
argo list --all-namespaces --since 24h
```

**Important**: This only shows workflows still in live Kubernetes CRDs. Completed workflows are purged within **5 seconds** of success (TTL strategy). Failed workflows are retained until the **4th failure** arrives (`retentionPolicy.failed: 3`). Everything else is in the Argo archive DB — visible in the UI but not via `argo list` without `ARGO_SERVER` configured.

---

## Step 7 — Report Format

Structure your findings as:

```
## Argo Workflow Errors — [DATE]

### Critical / Actionable
[List each unique error type, count, cluster, and recommended fix]

### Race Conditions
[List cron collision errors with workflow name and time]

### Infrastructure Noise (filtered)
[Brief count only — no detail needed]

### Cross-service Issues Surfaced in Argo Pods
[These belong to application teams, not Argo infra]
```

---

## Context: How Archival Works

Understanding this prevents false "no errors found" conclusions:

| Event | What happens to the CRD |
|---|---|
| Workflow succeeds | Deleted from Kubernetes in **~5 seconds**, written to archive DB |
| Workflow fails | Kept in Kubernetes until **4th failure** arrives, then evicted to archive |
| Archive TTL | Workflows stay in archive DB for **7 days** |
| `argo list` | Only sees live CRDs — misses all archived workflows |
| Argo UI | Hits the API server — sees both live + archive |

The Coralogix logs are the only complete, time-filterable view of what happened today regardless of archival state.

---

## Context: Argo Log Drain Latency

Logs are shipped via OpenTelemetry daemonset (`coralogix-opentelemetry-agent`) with:
- `batch.timeout: 1s` — flushes every second
- Expected latency: **1–3 seconds** from log write to Coralogix ingestion

For workflows that finished hours ago, all logs are guaranteed to be in Coralogix.