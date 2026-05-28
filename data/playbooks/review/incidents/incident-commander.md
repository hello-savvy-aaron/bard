---
source_incident: ""
source_title: "Incident Commander"
generated: 2026-03-28
last_updated: 2026-04-01
confluence_page_id: "6121390117"
version: "0.2"
owner: "Platform"
last_verified: 2026-04-01
---

# Incident Commander

---

## Is this playbook for you?

This playbook is for the person who is going to be the Incident Commander (IC) for a SEV-0 production incident.

You might be here because:

- You just received a Rootly page and need to know what to do right now
- You're on-call and a SEV-0 has been declared
- You've been handed command mid-incident from a previous IC

> 💡 **Key info:** The IC's main responsibility is to coordinate, communicate, and drive the team to a resolution. Upon confirmation of the outage, your first priority is to find the Incident Resolver.

---

## TLDR; Quick Reference

When paged, run through this in order. Details for each step follow below.

- [ ] **Acknowledge** the page within 5 min (auto-escalation fires at 5 min)
- [ ] **Open** the incident channel `#911-[title]` and post your opening message
- [ ] **Assign yourself** as Incident Commander in Rootly
- [ ] **Confirm Outage** — ask the declarer to provide a url and any replication steps
- [ ] **Assign the resolver** and give them a time-boxed brief of everything you have learned so far
- [ ] **Communicate ongoingly** — Provide updates via the incident Slack channel regularly, stay in contact with the incident resolver until the incident is resolved.
- [ ] **Resolve and Retrospect** — Update the incident to resolved, communicate the fix on the Slack channel, immediately go to work building the post-mortem.  This may require reaching out to people that were involved in the incident

---

## 1️⃣ Step 1: Acknowledge immediately

> ⚠️ **Warning:** Failure to acknowledge the incident within 5 minutes triggers an escalation to the platform lead. 5 minutes later, it escalates to the devs channel.

1. In Slack, Rootly, or the page that you received (via phone call, text, or app) -> click **Acknowledge**
2. Acknowledging stops the auto-escalation from continuing.

If you **cannot** take command right now (unavailable, conflict, mid-another-incident):
- Still acknowledge — this stops the escalation
- Immediately hand off by DMing or paging someone to take command for you: `/rootly incidents page [name]`
- Post in the incident channel: "Acking to stop escalation — handing to [NAME]"

> ⚠️ **Warning:** Once you acknowledge the incident, you must either act on it or transfer to another commander. You cannot go quiet.

---

## 2️⃣ Step 2: Establish command

1. Open the incident channel — link is in the Rootly notification and posted in `#911`
2. Assign yourself as commander: use the Rootly shortcut in the Slack channel, the Rootly web UI, or run `/rootly incidents update` and set yourself as commander
3. Post your opening message immediately — this starts the Rootly timeline for the post-mortem and lets people know that the issue is being worked on

> "I'm [NAME], the Incident Commander on this incident. I am currently confirming the outage, triaging the issue, and bringing in the right people to assist. There will be another update shortly as things progress."

**What to log in the decision log from this point forward:**
Decisions and findings made during the incident should be posted in the incident channel in this format:

> **UPDATE :** [what was decided] — owner: [NAME], expected result: [what we expect to see], verify by: [TIME]

This is the real-time record that feeds the post-mortem. You do not need a separate doc — the incident channel thread is the log.

> 📝 **Note:** Try to avoid discussing the incident in DMs or other channels. The incident channel feeds the post-mortem automatically. Discussions on other channels do not.

---

## 3️⃣ Step 3: Confirm the outage

While you're setting up command in Step 2, ask the person who declared the incident for any additional details such as scope, steps to reproduce, impact, etc... You are not investigating root cause here — you are reproducing the issue, understanding the impact and confirming that the SEV-0 declaration is correct.

Ask them:

- Can you reproduce it right now? Hit the affected URL and confirm the error.
- How many users are affected — all users, most users, one customer?
- Is it getting worse, stable, or recovering on its own?
- Any obvious first suspect — a recent deploy, a scheduled job, a vendor outage?

**Require two-point confirmation before treating anything as fact.** One signal is a hypothesis. Two independent signals — a monitor down AND customer reports, or a New Relic spike AND a failed health check — make it a fact. Mark hypotheses as hypotheses in the incident channel until confirmed.

**Based on what you find:**

| What you see | Action |
|---|---|
| Confirmed user impact, all or most users | Stay SEV-0 — proceed to Step 4 |
| Partial impact, recovering on its own | Confirm SEV-0 still applies — consider downgrade if impact is minor |
| Can't reproduce | Downgrade: cancel or resolve the Rootly incident, open Support case if needed |
| Duplicate of an open incident | Cancel this incident, redirect responders to the existing channel |

> 📋 **See also:** [Assess Severity](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122307596/Assess+Severity) — full severity definitions and downgrade procedure.

---

## 4️⃣ Step 4: Assign the resolver

The resolver owns the technical investigation and fix. Finding and briefing them is the highest-impact thing you do in the first 5 minutes.  The sooner you find the resolver, the sooner the outage can be restored.

**Who to look for:**
- Owns the affected service or the code that most likely caused the issue (git blame can help here)
- Available right now — responds quickly via slack

**How to find them:**
1. Recent deploy caused it → the deploying engineer is the first call; the New Relic deployment marker shows the commit author
2. Service-level issue → Confluence for squad ownership
3. Unclear → post in `#devs` from the incident channel: "SEV-0 on [service] — need a resolver immediately. Who owns this?"

**How to brief them** — once you have someone, invite them to the incident channel and brief them there.

> "[NAME] — you're resolver. [SERVICE] is [ERROR] for all users since [TIME]. New Relic: [link]. Give me your time estimate before you start investigating — how long until your first update?"

**Require a time estimate before they start.** This is not optional. "I need 5 minutes to check the logs" is the answer you want. If they don't give one, ask. This keeps the cadence anchored.

Log it as a decision:

> **DECISION :** Assigned [NAME] as resolver for [SERVICE] — first check-in by [TIME + estimate]

> ⚠️ **Warning:** Do not investigate yourself while waiting. Use that time for Steps 5 and 6.

> 📋 **See also:** [Engage Support](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122078231/Engage+Support) — how to find the owner, what to say, where to communicate, and update cadence.

---

## 5️⃣ Step 5: Notify stakeholders

Notify stakeholders as soon as the resolver is engaged — do not wait for root cause.  Always communicate via the incident Slack channel.  There is a pointer to the channel in the #911 channel, which everyone has access to.  Stakeholders / interested parties will see the message in 911 and link to the incident channel.

**External comms rule:** Never speculate on root cause, status, estimated fix, etc... Always confirm before communicating. "We are investigating elevated error rates on [service]" is the right level of detail until resolved.

---

## 6️⃣ Step 6: Wrap up

> 📋 **See also:** [Incident Resolution](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6121947153/Incident+Resolution) — the shared wrap-up procedure covering Rootly close-out, stakeholder comms, follow-up tickets, and post-mortem assessment.

IC-specific items to complete before or alongside that checklist:

- [ ] Update the Rootly incident to Mitigated once the impact has been contained / lessened
- [ ] Many incidents may not have a mitigation and go straight to resolved/closed
- [ ] Monitor the deployment to ensure incident is fully resolved — see [Monitor Deployment](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6078660621/Monitor+Deployment)
- [ ] Post the final resolution message in the incident channel:

- [ ] Create the post-mortem document in Rootly immediately after the incident — assign it to the resolver to add details.
- [ ] In some cases, you may need to call a meeting with the involved parties to get the complete story.
- [ ] Post-mortems must be completed within 48 hours of the incident occurrence

> 📝 **Note:** Post-mortem is required for every SEV-0 incident. As IC, you create it; the resolver fills it in.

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

> 📝 **Note:** Most Rootly actions can be completed via the Slack incident channel buttons or slash commands, the Rootly web UI, or the Rootly phone app.

| Item | Value |
|---|---|
| Acknowledge page | Slack — click **Acknowledge** in the Rootly page notification |
| Rootly commands | https://docs.rootly.com/integrations/slack/commands |
| Assign commander | Rootly shortcut in the incident channel, or `/rootly incidents update` |
| Page someone | `/rootly incidents page [name]` in Slack |
| Mark mitigated | `/rootly incidents mitigate` in Slack |
| Mark resolved | `/rootly incidents resolve` in Slack |
| Auto-escalation | Fires at **5 minutes** if no commander assigned → pages entire Platform Team |
| Incident channel | `#911-[title]` — auto-created, link posted in `#911`, auto-archives 1 week after closure |
| Related playbooks | [Assess Severity](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122307596/Assess+Severity), [Engage Support](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122078231/Engage+Support), [Incident Resolution](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6121947153/Incident+Resolution) |
