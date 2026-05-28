---
source_incident: ""
source_title: "Monitor Deployment"
generated: 2026-03-27
last_updated: 2026-04-01
confluence_page_id: "6078660621"
version: "0.3"
owner: "Platform"
last_verified: 2026-04-01
---

# Monitor Deployment

---

## Is this playbook for you?

This playbook is for verifying that a deployment was successful after merging a PR to main or triggering a manual deploy.

You might be here because:

- You just merged a PR to main
- You received a Slack deployment notification
- You want to confirm your change is live and healthy

---

## 1️⃣ Step 1: Verify the deployment is live

*Confirm your change made it to production before starting any monitoring.*

### 🔧 Method 1: Slack notification

Watch for a deployment notification in Slack after your PR merges.
- Notifications are posted to `#<application>-production-deployments`
- (e.g., `#ue-production-deployments`, `#unsurvey-production-deployments`).

Once you receive the notification, your change is live in production.

---

### 🔧 Method 2: Manual verification via the New Relic UI

1. **Change Tracking:** Navigate to your application in New Relic and open the Change Tracking menu. Your deployment should appear as the most recent entry.

---

### 🔧 Method 3: Watch GitHub Actions for deployment progress

1. Go to the repository on GitHub and click the **Actions** tab.
2. Find the workflow run triggered by your merge (look for the commit message or branch name).
3. Open the run and watch the job steps complete in real time.
4. A green checkmark on the deploy job confirms the artifact was built and pushed successfully.
```
# Quick CLI alternative — watch the most recent run for the current repo
gh run watch
```

> 📝 **Note:** GitHub Actions confirms the **pipeline succeeded**, not that the app is healthy in production. Always follow up with New Relic, Slack and a manual verification of the functionality to confirm the deploy.

---

## 2️⃣ Step 2: Monitor for regressions

*Watch for errors and slowdowns introduced by your change. Monitoring duration depends on the type of change.*

> 💡 **Key info:** The type of change determines how long to monitor and what signals matter — see the Quick Reference table in Step 2.


| Situation | What to watch | Time |
|---|---|---|
| Minor UI / copy change | Errors Inbox for spikes | ~30 min |
| Controller / model logic | Errors + transaction slowdowns | 1–2 hours |
| DB migrations / schema | Errors + slow queries + throughput | 2–4 hours |
| Infrastructure / config | Full error picture + performance | 4+ hours |

> 📝 **Note:** Some changes may require monitoring for a few days (e.g., gradual rollouts, infrequently-triggered code paths).

### 🔧 Method 1: Errors Inbox
Go to the New Relic Errors Inbox for your application. Look for any error spikes that correlate with your deployment timestamp.

> ⚠️ **Low-traffic pages:** Pages visited only a few times a day won't generate errors in New Relic unless someone actually hits them. Broken low-traffic pages have gone undetected for months as a result. Manually load any low-traffic pages affected by your change.

### 🔧 Method 2: Transactions
Review the New Relic Transactions page for any routes your change may affect. Compare response times before and after your deployment.

### 🔧 Method 3: AI-assisted monitoring (recommended)

In conjunction with the above listed manual verification steps, dispatch an AI agent of choice with access to the New Relic and Coralogix MCP servers to assist in the monitoring.

> 📋 **See also:** [New Relic MCP Setup](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6041862150/New+Relic+MCP+Setup) — detailed setup with OAuth and Claude Code instructions.

Once connected, have your AI:

1. **Find your deployment marker** — Your deploy will appear as a deployment marker in New Relic. Ask your AI to locate the most recent deployment for your application.
2. **Check for error regressions** — The primary question: "Did this deploy cause any new errors, error spikes, or visible degradation to the overall error picture?"
3. **Check for slow transactions** — Have your AI inspect transactions that hit any route potentially affected by your change. Confirm you have not made any traced transactions noticeably slower.

> 📝 **Note:** For longer monitoring windows, configure OpenCode or Claude Code with this playbook and the New Relic MCP. The agent will watch for errors and slowdowns while you context-switch to other work.

---

> 📝 **Note:** Steps 3–5 below only apply if a regression was detected. If monitoring was clean, jump straight to Step 6.

## 3️⃣ Step 3: Engage support

*If a regression is found, get the right person involved immediately.*

> 📋 **See also:** [Engage Support](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122078231/Engage+Support) — how to find the owner, what to say, where to communicate, and update cadence.

For deployment regressions, find the owner via the Slack deployment notification or the New Relic deployment marker — both show the commit SHA and author. Reach out the moment a regression is confirmed.

---

## 4️⃣ Step 4: Remediate

*Apply the fix based on root cause. Use the appropriate playbook below.*

If a regression is confirmed, use the appropriate playbook. In the Rootly issue, selecting an Incident Type (Code Breakage, Data Issue, Infrastructure, etc.) causes Rootly to attach the corresponding playbook automatically.

> 📋 **See also:** [Triage](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6116081666/Broken+Code) — for error spikes caused by a bad deploy (rollback, revert, fix PR options)

---

## 5️⃣ Step 5: Verify the fix

*Confirm the issue is resolved before declaring done.*

| Check | Tool | Threshold |
|---|---|---|
| Fix deployment marker visible | New Relic Change Tracking | Marker appears with correct commit SHA |
| No new or continuing error spikes | New Relic Errors Inbox | Error rate at or below pre-regression level for ≥10 minutes |
| Response times stable on affected routes | New Relic Transactions | p95 response time within normal range |
| Monitoring window complete | — | Same duration as Step 2 Quick Reference for your change type |

---

## 6️⃣ Step 6: Wrap up


Deployment-specific sign-off checklist:

- [ ] Deployment notification received in Slack
- [ ] Manually loaded the affected page(s) in production
- [ ] Located deployment marker in New Relic
- [ ] Checked Errors Inbox — no new errors or spikes
- [ ] Checked transactions — no slowdowns on affected routes
- [ ] Monitored for an appropriate time window (see Quick Reference)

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
