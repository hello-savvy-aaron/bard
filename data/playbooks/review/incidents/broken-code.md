---
source_incident: ""
source_title: "Code Breakage"
generated: 2026-03-27
last_updated: 2026-04-01
confluence_page_id: "6116081666"
version: "0.5"
owner: "Platform"
last_verified: 2026-04-01
---

# Broken Code

---

## Is this playbook for you?

This playbook is for investigating and remediating a production failure caused by a bad code deploy.

You might be here because:

- You were paged or notified about errors shortly after a deployment
- You see an error spike in New Relic aligned with a deployment marker
- You suspect a recent code change is causing 500s or degraded behavior

> 💡 **Key info:** Identify the **affected application**. If you received an alert, the application name is in the notification.

---

> 📋 **See also:** [Assess Severity](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122307596/Assess+Severity) — use this first to determine whether to declare a Rootly incident (SEV-0) or open a Support case (SEV-1/2/3).

---

## Quick Reference

| Situation | Action | Time |
|---|---|---|
| App is broken NOW | Gandalf `/rollback` | ~1-2 min |
| Know the bad PR, app is stable | GitHub Revert PR | ~15-30 min via pipeline |
| Not sure what broke | Timebox 5-10 min, then rollback | ~10 min |
| Degradation, not outage | Fix PR in application repo | Varies |

---

## 1️⃣ Step 1: Verify the outage

*Confirm the issue is real and correlate it to a deployment before escalating or acting.*

> ⚠️ **Rollback NOW if:** deploy marker aligns with the spike, 100% failure rate, or bad PR is known.
>
> 📝 **Timebox 5-10 min if:** partial degradation, unclear correlation, or system was already marginal.

### Check New Relic for a deployment marker

1. Navigate to [New Relic Errors Inbox](https://one.newrelic.com/errors-inbox) → select your application → **Group errors tab**
2. Look for a vertical deployment marker aligned with the error spike
3. Click the marker — it shows the commit SHA, author, and timestamp
4. Compare error rate before and after the marker to confirm correlation

> 📝 **Note:** If there is no marker, the deployment may not have tracked correctly. Check GitHub Actions for recent deploys to the affected application.

### Assess impact

Before engaging support, quickly scope the blast radius:

- How many users are affected — all users, specific routes, one customer?
- Is the entire application down, or only certain endpoints?
- Is the error rate 100% (full outage) or partial degradation?
- Are other applications affected, or just this one?

---

## 2️⃣ Step 2: Engage support

*Get the right person involved immediately. Don't wait until investigation is complete.*

> 📋 **See also:** [Engage Support](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122078231/Engage+Support) — how to find the owner, what to say, where to communicate, and update cadence.

For code breakage specifically, find the owner via the deployment marker:

1. Click the deployment marker in New Relic — it shows the **commit SHA and author**
2. Open the commit in GitHub to find the **associated PR and squad**
3. Share the error, the marker link, and the suspected PR in the incident channel — ask for the **specific URL** where the issue occurs and crosscheck similar endpoints to scope the blast radius

---

## 3️⃣ Step 3: Investigate

*Gather the information the resolver needs to diagnose root cause.*

| 🔧 | Method | How | When to use |
|---|---|---|---|
| 1 | **New Relic deployment marker** | All Entities → app → Errors Inbox → Group errors tab; click the vertical marker for commit SHA, author, and timestamp | First stop — confirms whether the error spike correlates with a specific deploy |
| 2 | **New Relic NRQL** | Compare error counts before/after deploy; facet by `error.class` to surface new classes | Quantify blast radius and identify new error classes (e.g., `NoMethodError`, `KeyError`) |

If you haven't confirmed the deployment marker yet (from Step 1), do that first. Once you have the commit and timing, use NRQL to dig into the error detail.

```sql
-- Error count: before vs. after
SELECT count(*) FROM TransactionError
WHERE appName = '<APP_NAME>'
SINCE 30 minutes ago COMPARE WITH 1 hour ago

-- New error classes since deploy
SELECT count(*) FROM TransactionError
WHERE appName = '<APP_NAME>'
SINCE 30 minutes ago FACET error.class LIMIT 20
```

**What to look for:**

- **Normal:** Error count roughly the same before and after deploy; no new error classes
- **Abnormal:** Error count jumps 2x+ after deploy, or new classes appear that didn't exist before (e.g., `NoMethodError`, `KeyError`, `TypeError`)
- **Critical:** 100% failure rate on affected transactions, or error count in thousands within minutes

---

## 4️⃣ Step 4: Remediate

*Apply the fix based on root cause. Choose the method that matches the situation.*

### 🔧 Method 1: Gandalf `/rollback` (fastest — use when production is down)

Use when production is fully down or time-critical. Reverts in ~1–2 min.

1. Type `/rollback` in Slack
2. Select the application and the version to roll back to
3. Submit — Gandalf reverts the kustomization file and pauses CI/CD

> 📝 **Note:** Not all applications are registered in Gandalf. Confirm before relying on it.

After the fix is deployed, type `/resume` in Slack to re-enable the pipeline.

> 📝 **Note:** Requires membership in the engineers Slack usergroup.

---

### 🔧 Method 2: GitHub Revert PR (safer — use when there is time)

Cleaner audit trail. Takes ~15–30 min through the pipeline.

1. Open the merged PR in GitHub and click **Revert**
2. Keep the original PR title prefix — do not use `revert:` (causes CI issues)

> 📝 **Note:** G2's commit-based CI/CD parses the prefix to determine release type. The `revert:` prefix triggers a release that can conflict with an in-flight rollback. Using `[REVERT]` in the PR body avoids this.

3. Add `[REVERT]` in the PR body to flag it
4. Get it reviewed and merged — CI/CD handles the deploy

---

### 🔧 Method 3: Fix PR (degradation only)

For degraded performance or non-critical bugs — not a full outage. Coordinate with the code owner for a fix PR through the normal workflow.

> ⚠️ **Warning:** Simple fixes can make things worse mid-incident. Default to revert unless you're certain of the root cause and it's trivial.

---

## 5️⃣ Step 5: Verify the fix

*Confirm the issue is resolved before declaring done.*

| Check | Tool | Threshold |
|---|---|---|
| Error rate returned to pre-incident level | New Relic Errors Inbox | Error rate within normal range for ≥10 minutes |
| Affected endpoints responding | Browser / curl | HTTP 200 on all affected routes |
| Fix deployment marker visible | New Relic Change Tracking | Marker appears with correct commit SHA |
| No new error classes introduced by fix | New Relic NRQL | Zero new `error.class` values post-fix deploy |
| Feature works end-to-end | Manual test | Incident creator retests and confirms |

> 📝 **Note:** Monitor for at least 15 minutes after the fix deploy before declaring resolved. Some regressions are only visible under sustained traffic.

---

## 6️⃣ Step 6: Wrap up

> 📋 **See also:** [Incident Resolution](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6121947153/Incident+Resolution) — the shared wrap-up procedure covering Rootly close-out, stakeholder comms, follow-up tickets, and post-mortem assessment.

### Closing a Rootly alert

If this was an alert only (no incident declared):

- [ ] Confirm the alert condition has cleared in Rootly
- [ ] Mark the alert resolved in Rootly
- [ ] Post a one-line resolution summary in the Slack thread where it was discussed
- [ ] If Gandalf `/rollback` was used: run `/resume` in Slack to re-enable the CI/CD pipeline
- [ ] Open a Jira ticket to re-introduce the reverted change with the bug fixed
- [ ] If any monitoring gap was identified, file a Jira ticket before closing

### Closing a Rootly incident

If an incident was declared, the close process is more formal:

- [ ] Confirm the fix is stable — metrics back to baseline, no new errors
- [ ] Mark the incident **Resolved** in Rootly
- [ ] Write an incident summary in Rootly (what happened, when, how it was fixed)
- [ ] Confirm the revert or fix PR is linked in the Rootly incident record
- [ ] Post a final resolution message in the Rootly incident channel
- [ ] Notify all stakeholders who were looped in during the incident
- [ ] If Gandalf `/rollback` was used: run `/resume` in Slack to re-enable the CI/CD pipeline
- [ ] Open a Jira ticket to re-introduce the reverted change with the bug fixed (assign to the PR author's squad)
- [ ] File a Jira ticket for any additional code, config, or monitoring follow-up work

### Retrospective

The retrospective is how the team learns from the incident. Do not skip it.

A post-mortem sync (30–60 min) is required for every SEV-0 incident — schedule it within 48 hours of resolution. For alerts that didn't escalate to an incident, an async write-up in the Jira ticket is sufficient.

**Retro questions to cover:**

1. **What happened?** — Summarize the timeline from first signal to resolution
2. **What was the impact?** — Users affected, duration, revenue or SLA implications
3. **What worked well?** — Detection, response, comms, tooling
4. **What did not work?** — What slowed us down or made things worse
5. **What would have caught this sooner?** — See Monitoring Gap Analysis below

### Monitoring gap analysis

For every incident, ask these four questions and file a Jira ticket for each gap identified:

| Question | What to look for |
|---|---|
| Could we have caught this sooner? | Missing alert for the error class, missing uptime monitor, no deployment verification check |
| Could we have known the blast radius faster? | No per-endpoint error breakdown, no user impact metric, no traffic dashboard |
| Could we have remediated faster? | No runbook linked from the alert, Gandalf not configured, unclear ownership |
| Could we have prevented it entirely? | Missing test coverage, no staging environment validation, no feature flag |

> The goal: every incident leaves the system better monitored than before it happened. If you close an incident without filing at least one monitoring improvement ticket, you have not finished the job.

### Reviewer Sign-off

| Reviewer | Role | Status | Date | Notes |
|---|---|---|---|---|
| Ankesh Thukar | | ⏳ Pending | — | |
| Patrick Arnett | | ⏳ Pending | — | |
| Flavius Buzila | | ⏳ Pending | — | |
| Jack Shuff | | ⏳ Pending | — | |
| Dushyant Rahagandale | | ⏳ Pending | — | |
| Tomas Caraccia | | ⏳ Pending | — | |

---

## Reference

| Item | Value |
|---|---|
| Gandalf `/rollback` access | Engineers Slack usergroup |
| Gandalf `/resume` | Re-enables CI/CD pipeline after rollback |

> See the consolidated reference index: [IC Prerequisites](../shared/prerequisites.md#reference)
