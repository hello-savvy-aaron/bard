---
source_incident: ""
source_title: "Argo Workflow Failed"
generated: 2026-03-27
last_updated: 2026-04-01
confluence_page_id: "6098124835"
version: "0.5"
owner: "Platform"
last_verified: 2026-04-01
---

# Argo Workflow

---

## Is this playbook for you?

This playbook is for investigating a failed Argo workflow.

You might be here because:

- You were paged or notified about a workflow failure (Rootly, Slack `#ds-observability`, or another channel)
- You noticed a failed workflow in the Argo UI
- You are investigating a specific workflow you believe has failed

> 💡 **Key info:** Identify the **workflow name** and **namespace**. Alerts include both, plus a direct link to the Argo UI.

---

## 1️⃣ Step 1: Verify the outage

*Confirm the workflow has actually failed and identify its name and namespace before escalating.*

### 🔧 Method 1: From an alert (recommended)

Click the link in the alert to open the workflow in the Argo Workflows UI at `argowf.<environment>.g2.com`.

**Main Workflow URL:** https://argowf.production.g2.com/workflows

---

---

## 2️⃣ Step 2: Engage support

> 📋 **See also:** [Engage Support](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122078231/Engage+Support) — how to find the owner, what to say, where to communicate, and update cadence.

Argo Workflow failures are owned by the Data Science team. Contact in this order:

| Contact | Timezone | Role |
|---|---|---|
| Vaibhav | IST (UTC+5:30) | Data Science on-call (primary) |
| Owen Tannenbaum | US | Data Science (stateside fallback) |
| `#ds-observability` | — | Post in the alert thread if neither contact responds within 15 min |

Find the failure notification in `#ds-observability` — it includes the workflow name, namespace, and error. Ping the right person in that thread and share details as you find them.

---

## 3️⃣ Step 3: Investigate

*Gather the information the resolver needs to diagnose root cause.*

> ⚠️ **Timebox:** If the root cause is not clear within 15 minutes, you may ask the assigned incident resolver (typically Data Science team (Vaibhav, Owen)) if they need assistance and would like you to engage additional resources. Typically though, Argo workflow internals require domain expertise.

| 🔧 | Method | How | When to use |
|---|---|---|---|
| 1 | **Coralogix MCP** | Provide namespace, workflow name, and failure time window | Pod is gone (cleaned up by Argo) — logs persist after pod deletion |
| 2 | **Coralogix DataPrime** | Query by `$l.applicationname == '<namespace>'` and `$l.subsystemname == 'integration'` or `'workflow-controller'` | Precise filtering when MCP isn't available, or to cross-reference controller vs. pod logs |


For `.status.nodes`, look at:

- **`.status.phase`** — overall result (`Failed` or `Error`)
- **`.status.nodes`** — per-step detail: `phase`, `message`, timing

The `message` field has the error detail.

> 📝 **Note:** Pods are cleaned up quickly. If the pod is gone, use Coralogix — see Step 4.

**Share what you find with the resolver immediately.**

---

## 4️⃣ Step 4: Get logs from Coralogix

*If the pod is gone, Coralogix is the next stop — logs persist after pod deletion.*

If the pod is gone (cleaned up by Argo), you won't find any logs on on the pod. Coralogix is the next stop — logs ship there via OpenTelemetry and persist after pod deletion.

Pod logs (`main` container stdout/stderr) tell you *why* it failed. `.status.nodes[].message` only tells you *that* it failed.

Two relevant log types:

- **Controller logs** (`subsystemname: workflow-controller`) — phase transitions, exit codes
- **Pod logs** (`subsystemname: integration`) — actual application output (usually what you want)

---

### 🔧 Method 1: Use the Coralogix MCP (recommended)

Provide the namespace, workflow name, and failure time window. Fastest path to root cause.

> 📋 **See also:** [Coralogix MCP Setup](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122471425/Coralogix+MCP+Setup) — configure the MCP to query logs interactively.

---

### 🔧 Method 2: Query Coralogix directly (DataPrime)

Pod logs:
```
source logs
  | filter $l.applicationname == '<namespace>'
  | filter $l.subsystemname == 'integration'
  | filter $d.logRecord.body ~ '<workflow-name>'
```

Controller logs:
```
source logs
  | filter $l.applicationname == 'argo-workflows'
  | filter $l.subsystemname == 'workflow-controller'
  | filter $d.logRecord.body ~ '<workflow-name>'
```

Replace `<namespace>` with the workflow's Kubernetes namespace (e.g. `argo-workflows`, `argo-reviews`, `argo-grid`).

**Share stack traces, error messages, and connection failures with the resolver.**

---

## 5️⃣ Step 5: Remediate

*Apply the fix based on root cause. Work with the resolver from Step 2 to decide the action.*

Based on what you found in Steps 3–4:

| Root cause | Action |
|---|---|
| Application bug (code error, missing dependency) | File a Jira ticket; resolver deploys a fix; re-run after fix is live |
| Infrastructure issue (OOMKill, node failure) | Resolver addresses infrastructure; re-run after confirmed stable |
| Transient failure (network blip, upstream timeout) | Re-run immediately after confirming the upstream is healthy |
| Data issue (bad input, schema mismatch) | Resolve the data problem before re-running |

> ⚠️ **Do not resubmit without diagnosing first and having a clear understanding of repercussions of doing so.** Not all workflows are idempotent — resubmitting can cause duplicate data processing or partial state.

For CronWorkflows, the next scheduled run happens automatically. If you need an immediate re-run after the issue is resolved, use **Resubmit** in the Argo UI.

---

## 6️⃣ Step 6: Wrap up

> 📋 **See also:** [Incident Resolution](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6121947153/Incident+Resolution) — the shared wrap-up procedure covering Rootly close-out, stakeholder comms, follow-up tickets, and post-mortem assessment.

Argo Workflow-specific items to complete before or alongside that checklist:

- [ ] Confirm the workflow completed successfully after re-run (check phase is `Succeeded` in the Argo UI)
- [ ] For CronWorkflows: confirm the next scheduled run completes cleanly without intervention
- [ ] File a Jira ticket if root cause requires a code or config fix — include the workflow name, namespace, error message, and what was done to resolve it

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
