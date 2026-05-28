---
source_incident: ""
source_title: "Engage Support"
generated: 2026-03-28
last_updated: 2026-04-01
confluence_page_id: "6122078231"
version: "0.2"
owner: "Platform"
last_verified: 2026-04-01
---

# Engage Support

---

## Is this playbook for you?

This playbook is the shared procedure for finding the right person to fix an issue and keeping communication in the right place.

You might be here because:

- You're not sure who owns an affected service or how to reach them
- You've confirmed an incident is real and need to find the owner
- Another playbook directed you here for the "Engage support" step

> 💡 **Key info:** Your job at this step is to get the right person involved — not to fix the issue yourself. Reach out the moment the issue is confirmed.

---

## 1️⃣ Step 1: Find the owner

Use the fastest available signal to identify who owns the broken service or code.

### If triggered by a deployment

1. Find the **deployment marker** in New Relic (All Entities → app → Errors Inbox → Group errors tab)
- you can also see deployment markers from the change tracking menu, however the errors inbox view gives you an immediate view of both the deployment and any errors that followed.  This is typically more useful.
2. Click the marker — it shows the **commit SHA, author, and timestamp**

### If triggered by a monitor or alert

1. Check the alert notification — the service name is usually in the payload

### If ownership is unclear

- Check the Squad List in Confluence for the squad that owns that service: `https://g2crowd.atlassian.net/wiki/x/BgDhSQE`
- Post in `#platform` with the service name, the error, and what you've already checked
- Quickly escalate the message to `#devs` if `#platform` doesn't get you a response within a few minutes (adjust based on incident urgency)
- Escalate fast and keep investigating in parallel

> 📝 **Note:** While we don't want to bother engineers unnecessarily, it is better to reach out to too many people and get a faster resolution than reach out to too few people, then wait, then reach out to more, etc. and end up with a slower resolution.

---

## 2️⃣ Step 2: Reach out

Contact the owner directly. Be brief and specific — give them everything they need to act immediately.

**What to include in your first message:**

- When it started
- What is broken (service name, affected URL or endpoint)
- Description of the error (error class, status code, or symptom)
- How to reproduce
- A direct link to any evidence collected (New Relic Errors Inbox, deployment marker, Argo UI, etc.)

**Example:**

> "Hey — g2.com category pages are returning 500s since the deploy at 14:20 UTC. Looks related to your PR #4821. Here's the error in New Relic: [link]. Can you take a look?"

> ⚠️ **Priority:** Send this message the moment the issue is confirmed.

After receiving confirmation that the person agrees to investigate the issue:

- Invite them to the Slack incident channel
- Assign them as the Incident Resolver in the Rootly incident
- Provide an update about it in the Incident channel

---

## 3️⃣ Step 3: Communicate in the right place

All communication during an incident needs to happen in the Slack incident channel so it feeds into the post-mortem automatically.

| Situation | Where to communicate |
|---|---|
| SEV-0 — Rootly incident declared | The auto-created incident channel `#911-[title]` (link posted in `#911`) |
| Alert only, no incident declared | the corresponding monitoring or squad channel |
| No formal alert or incident | Squad or team channel |

> ⚠️ **Warning:** Do not use DMs or other channels for incident communication. Anything said outside the designated channel won't be captured in the post-mortem — it will have to be reconstructed by hand.

**Post updates on this cadence** for active SEV-0 incidents:

- **Immediately** when the issue is confirmed — don't wait for root cause
- **Every 15–30 minutes** while active, even if there is nothing new to report
- **Immediately** As new information becomes available such as
  - Root cause identified
  - Fix is underway
  - Fix complete, waiting for deployment
  - Fix live, incident resolved

- **Once more** when the incident is fully resolved and stable

### Communication templates

Copy and adapt these for common update scenarios:

**Opening update (incident just declared):**

> We are investigating [symptom] on [service/URL]. Impact: [scope — all users / specific pages / one customer]. We are working to identify the root cause and will provide an update in [15–30] minutes.

**Root cause identified:**

> Root cause identified: [brief description]. [Resolver name] is working on [action — rollback / fix PR / config change]. Expected resolution: [time estimate]. Next update in [15–30] minutes.

**Fix deployed, monitoring:**

> A fix has been deployed for [service]. We are monitoring to confirm the issue is fully resolved. Affected [endpoints/pages] appear to be recovering. Next update in [15] minutes.

**Incident resolved:**

> [Service] is fully restored. Root cause: [one sentence]. Fix: [one sentence]. Total impact duration: [X minutes/hours]. Follow-up tickets have been filed. Post-mortem will be scheduled within 48 hours.

---

## 4️⃣ Step 4: Keep the owner unblocked

Once the owner is engaged, your job shifts to making sure they have everything they need.

- Share findings from your investigation as you find them — don't wait for the full picture
- If they need access they don't have (Coralogix, New Relic), help them get it or pull data for them
- If they go quiet, ping them in the incident channel — don't assume they're working on it
- If the owner can't be reached within 15 minutes, escalate to their squad lead or `#platform`
- Engage additional resources to help as needed

---

## 5️⃣ Step 5: Keep Troubleshooting

In addition to supporting the Resolver and communicating regular updates, you should continue to investigate, troubleshoot, and assist with resolution any way that you can.

## 6️⃣ Step 6: Wrap up

When the fix is deployed and verified, resolve the incident.  Be sure to get as much detail as possible from the resolver about the incident for the post-mortem.

> 📋 **See also:** [Incident Resolution](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6121947153/Incident+Resolution) — shared wrap-up procedure covering Rootly close-out, stakeholder comms, follow-up tickets, and post-mortem.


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

> See the consolidated reference index: [IC Prerequisites](../shared/prerequisites.md#reference)
