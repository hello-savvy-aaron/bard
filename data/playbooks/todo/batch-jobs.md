---
source_incident: ""
source_title: "Batch Jobs"
generated: 2026-03-31
last_updated: 2026-04-01
confluence_page_id: "6099042372"
version: "0.1"
owner: "Platform"
---

# Batch Jobs

---

## Is this playbook for you?

This playbook is for investigating a failed or stuck batch job (Sidekiq, scheduled rake tasks, or other background processing).

You might be here because:

- You received an alert about a failed or stuck Sidekiq job
- A scheduled task did not run at its expected time
- Users report missing data that should have been populated by a background process

> 💡 **Key info:** Identify the **job name, queue, and expected schedule**. If you received an alert, the job name is in the notification.

---

> 📋 **See also:** [Assess Severity](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122307596/Assess+Severity) — use this first to determine whether to declare a Rootly incident (SEV-0) or open a support case (SEV-1/2/3).

---

## 1️⃣ Step 1: Verify the outage

*Confirm the job has actually failed and identify its scope before escalating.*

### Check Sidekiq

1. Navigate to [Sidekiq Admin](https://admin.g2.com/admin/login) and log in
2. Check the **Retries** tab — failed jobs appear here with error class and message
3. Check the **Dead** tab — jobs that exhausted all retries land here
4. Check the **Scheduled** tab — confirm the job is scheduled and hasn't been accidentally removed
5. Check the **Busy** tab — a stuck job may still show as running

### Check Coralogix

Filter by the application name and look for error messages correlated with the job name and expected run time.

> 📋 **See also:** [Coralogix MCP Setup](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122471425/Coralogix+MCP+Setup) — configure the MCP to query logs interactively.


> ⚠️ **Timebox:** If you cannot confirm the failure within 10 minutes, escalate to the owning squad immediately.

---

## 2️⃣ Step 2: Engage support

*Get the right person involved immediately. Don't wait until investigation is complete.*

> 📋 **See also:** [Engage Support](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122078231/Engage+Support) — how to find the owner, what to say, where to communicate, and update cadence.

The owner is the squad that owns the job's code. Check the Confluence squad list to identify them. Share the job name, the error message from Sidekiq or Coralogix, and the time it failed.

---

## 3️⃣ Step 3: Investigate

*Gather the information the resolver needs to diagnose root cause.*

| 🔧 | Method | How | When to use |
|---|---|---|---|
| 1 | **Sidekiq Admin** | Check Retries/Dead tabs for error class and backtrace | First stop — shows the exact error and stack trace |
| 2 | **Coralogix** | Filter by application and job name; look for error logs around the expected run time | Confirms errors from the application layer, especially if job was cleared from Sidekiq |
| 3 | **New Relic APM** | Check the application's Transactions tab — background jobs appear as non-web transactions | Identifies performance degradation or timeout patterns |

### Triage questions

- Is this a one-time failure or has it failed repeatedly?
- Did the job partially complete (some records processed, some not)?
- Was there a recent deploy that could have introduced a bug in the job's code?
- Is the failure in the job itself or in a downstream dependency (database, API, external service)?
- Is the queue backed up (Sidekiq queue size growing)?

---

## 4️⃣ Step 4: Remediate

*Apply the fix based on root cause. Work with the resolver to decide the action.*

| Root cause | Action |
|---|---|
| Transient failure (network blip, timeout) | Retry the job from the Sidekiq Retries tab — confirm upstream is healthy first |
| Application bug (code error, missing dependency) | File a Jira ticket; resolver deploys a fix; retry after fix is live |
| Data issue (bad input, missing record) | Resolve the data problem before retrying |
| Queue backup / resource exhaustion | Investigate queue depth and worker capacity; scale Sidekiq workers if needed — coordinate with infrastructure |
| Downstream dependency failure | Confirm the dependency is healthy before retrying |

> ⚠️ **Warning:** Not all jobs are idempotent. Retrying a partially-completed job can cause duplicate processing. Check with the code owner before retrying if unsure.

---

## 5️⃣ Step 5: Verify the fix

*Confirm the issue is resolved before declaring done.*

1. Retry the job and confirm it completes successfully in the Sidekiq Busy → then check it no longer appears in Retries/Dead
2. Check New Relic — confirm no new errors on the job's transaction
3. If the job produces output (data, emails, reports), verify the output is correct
4. Monitor the next scheduled run to confirm it completes without intervention

---

## 6️⃣ Step 6: Wrap up

> 📋 **See also:** [Incident Resolution](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6121947153/Incident+Resolution) — the shared wrap-up procedure covering Rootly close-out, stakeholder comms, follow-up tickets, and post-mortem assessment.

Batch job-specific items to complete before or alongside that checklist:

- [ ] Confirm the job completed successfully after retry or fix
- [ ] For scheduled jobs: confirm the next scheduled run completes cleanly without intervention
- [ ] If the job was stuck in Dead queue: check whether any data was left in a partial state and file a Jira ticket if cleanup is needed
- [ ] If the failure was due to a missing alert or monitoring gap, file a Jira ticket to add monitoring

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

> See the consolidated reference index: [IC Prerequisites](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122405889/IC+Prerequisites)


Notes

### Sidekiq Admin UI — Retries
- Turn on polling if no jobs visible
- Search by job name in Coralogix
- Can retry from web UI
- Jobs can run out of memory (e.g., job 117)
- Avoid long-running jobs (e.g., Report Contacts)