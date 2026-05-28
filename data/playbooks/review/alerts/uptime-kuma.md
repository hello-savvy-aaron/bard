---
source_incident: ""
source_title: "Uptime Kuma Monitoring"
generated: 2026-03-27
last_updated: 2026-04-01
confluence_page_id: "6097338384"
version: "0.4"
owner: "Platform"
last_verified: 2026-04-01
---

# Uptime Kuma Alert

---

## Is this playbook for you?

This playbook is for responding to Uptime Kuma alerts and outages.

You might be here because:

- You received an Uptime Kuma alert in Rootly, Slack, or another channel
- You see one or more monitors in the red in the Uptime Kuma dashboard
- Users or customers are reporting the site or a service is down

> 💡 **Key info:** Identify the **affected URL or monitor name**. If you received an alert, both are in the payload.


> 📋 **See also:** [IC Prerequisites](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122405889/IC+Prerequisites) — access checklist, tooling setup, and reference index for on-call readiness.

---

## 1️⃣ Step 1: Verify the outage

### 🔧 Method 1: Visit the URL live in production

1. Open the Uptime Kuma alert notification
2. The affected monitor and prod URL are in the title and body of the alert
3. Go to the URL and confirm whether the page loads or returns an error

---

### 🔧 Method 2: Visit Uptime Kuma

1. Navigate to [Uptime Kuma](https://uptime.tools.g2.com/dashboard)
2. Visually scan all monitors — look for anything in red
3. Click the red monitor to open the detail view
4. Click the URL at the top of the detail page to verify in a browser

---

> ⚠️ **Widespread outage?** If this justifies a SEV-0 / 911, open a Rootly incident immediately.

> 📝 **Note:** Create a Rootly incident — run `/incident new` in Slack to start one immediately.

---

## 2️⃣ Step 2: Engage support

> 📋 **See also:** [Engage Support](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122078231/Engage+Support) — how to find the owner, what to say, where to communicate, and update cadence.

The monitor name in the Uptime Kuma alert maps directly to the service. Search Confluence for the squad that owns it and reach out immediately — don't wait for investigation to complete.

---

## 3️⃣ Step 3: Investigate

> ⚠️ **Timebox:** If you and the incident resolver cannot identify the root cause within 15 minutes, escalate to the owning squad or `#platform-architecture`. If the outage is widespread, escalate immediately — do not wait for the timebox.

| 🔧 | Method | How | When to use |
|---|---|---|---|
| 2 | **Check New Relic errors** | Load the downed URL a few times, then open Errors Inbox (last 5 min) | Confirms code-level errors with stack trace and error class |
| 3 | **Interrogate logs** | Coralogix |
| 4 | **Replicate locally** | Run the service locally and tail logs | Reproduce the failure safely without touching production |
| 5 | **Argo CD** | Connect to production and visually inspect application status
| 6 | **Ask AI** | Open Claude Code or OpenCode with the New Relic MCP and/or Coralogix MCP connected. Provide the affected URL, error message, and time window. Ask: "What's causing errors on [URL] since [time]?" | Fastest triage when you're not sure where to look; works best with MCPs configured |

---

## 4️⃣ Step 4: Remediate

> 📝 **Note:** Remediation depends on root cause. Use the appropriate playbook or action below.

| Root Cause | Action |
|---|---|
| **Bad code / bad deploy** | 📋 [Code Breakage Playbook](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6116081666/Broken+Code) — rollback, revert, and fix options |
| **Database degradation** | 📋 [Database Degradation Playbook](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6097109007/Database+Degradation) — slow queries, missing indexes, vacuum issues |
| **Infrastructure / pod issue** | Check pod status in ArgoCD; escalate to `#platform-architecture` if pods are crash-looping, OOMKilled, or not scheduling, degraded, not syncing, etc... |
| **Upstream dependency failure** | Confirm the third-party service status page; wait for recovery or activate fallback if available |
| **DDoS / traffic anomaly** | Check Cloudflare & Datadome for blocked/challenged request spikes; escalate to IC if confirmed attack |


---

## 5️⃣ Step 5: Verify the fix

1. Return to Uptime Kuma and confirm the affected monitor(s) turn green
2. Click the monitor URL manually and confirm the page loads
3. Monitor Uptime Kuma for 5–10 minutes to ensure stability
4. Confirm no related monitors have newly gone red

---

## 6️⃣ Step 6: Wrap up

> 📋 **See also:** [Incident Resolution](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6121947153/Incident+Resolution) — the shared wrap-up procedure covering Rootly close-out, stakeholder comms, follow-up tickets, and post-mortem assessment.

Uptime Kuma-specific items to complete before or alongside that checklist:

- [ ] Confirm all affected monitors are green in Uptime Kuma
- [ ] Resolve or cancel the Rootly alert that triggered this response
- [ ] Resolve or cancel the Rootly incident if one was created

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
