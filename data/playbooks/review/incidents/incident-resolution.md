---
source_incident: ""
source_title: "Incident Resolution"
generated: 2026-03-28
last_updated: 2026-04-01
confluence_page_id: "6121947153"
version: "0.2"
owner: "Platform"
last_verified: 2026-04-01
---

# Incident Resolution

---

## Is this playbook for you?

This playbook is the shared wrap-up procedure for closing out any production incident after the fix has been verified.

You might be here because:

- Another playbook (Code Breakage, Database Degradation, DDoS, etc.) directed you here at Step 6
- The fix is deployed and metrics look stable
- You need to close the loop — Rootly, stakeholder comms, follow-up tickets, and post-mortem assessment

> 💡 **Key info:** Do not start this playbook until the fix is live and metrics are stable.

---

## 1️⃣ Step 1: Confirm resolution

Confirm the incident is actually resolved before closing anything out.

1. Attempt to reproduce the error - ensure it is gone.
2. Check New Relic — error rates and response times back to pre-incident baseline
3. Check affected endpoints or pages — confirm they load and work correctly
4. Ensure metrics have returned to their **pre-incident levels**

> ⚠️ **Warning:** A drop in errors doesn't always mean resolution. If traffic also dropped (users gave up or were blocked), the error rate may look normal while the problem persists. Confirm real user traffic is healthy.

---

## 2️⃣ Step 2: Close the Rootly incident

1. Open the Rootly incident either from the Slack incident channel or Rootly.
2. **Update the incident timeline** — add a final entry: what was done, when the fix was deployed, and when metrics returned to baseline.  Include a link to the PR if there was one.
3. Set the status to **Mitigated** as soon as the impact has been lessened below a SEV-0 (partial fixes do occur and that can count as mitigation)
4. Set the status to **Resolved** once you've verified the follow-up steps below
5. Link the fix — attach the revert PR, fix PR, Jira ticket and any other helpful info to the Rootly incident.
6. Gather information for the post-mortem from the Incident Resolver and anyone else involved.  This may happen async through the Slack channel, or in some cases a retrospective meeting may be necessary - set that up.

> 📝 **Note:** "Mitigated" means the user impact is stopped or greatly lessened. "Resolved" means root cause has been addressed and the issue is completely gone.

There may be cases where part of the incident is fixed quickly while some breakage remains.  If the severity has dropped below SEV-0, and the fix will not be available that day, go ahead and close out the incident.  The incident is supposed to represent emergency / SEV-0 resolution time.  Leaving it open for days waiting for a final, perfect fix, skews important metrics like time to resolve.

By definition, a breakage that takes days to fix is not a SEV-0.  Most SEV-0s at G2 are resolved in about 1 hour.

---

## 3️⃣ Step 3: Notify stakeholders

Notify the right people — don't leave anyone in the dark after a production incident.

### Internal Comms

When Rootly creates an incident, it automatically posts a message in `#911` with a link to a dedicated incident Slack channel named `#911-[title]`. **All incident communication should happen in that channel** — not in `#911`, not in DMs, not in team channels.

> ⚠️ **Why this matters:** All conversations in the incident channel are captured and fed directly into the incident timeline and post-mortem.  Decisions, findings, and updates made in DMs or other channels won't be there so when it's time to write the post-mortem — someone will have to reconstruct that information by hand.

1. Post the resolution update **in the incident Slack channel**
2. Explain what happened and how it was fixed.
3. Review and post a concise summary of everything that happened so people don't have to dig through all the chatter in the channel.
4. Call out impacts, repercussions, and next steps if needed.
5. Assign action items as needed.  Many incidents are resolved in the moment but require additional follow-up items.
6. Give a shout-out to the incident resolver and anyone else who participated.

### External notification (if customer-facing)

If the incident was visible to customers or a status page was updated:

1. Update the status page — mark the incident as resolved with a brief description of what was affected and when it was fixed
2. Coordinate with Customer Success or Support if customer tickets were opened — they need to know the incident is resolved so they can follow up with affected customers
3. Note you are only responsible for internal comms, customer messaging will be handled by Support or other departments.

> ⚠️ **Warning:** Be precise in your communications.  Don't speculate, and don't report anything unless you are sure about it.

---

## 4️⃣ Step 4: Notify the code owner (code incidents only)

If the incident involved a code revert or a bad deploy, close the loop with the PR author.

1. Post in the incident channel — tag the author directly (you may need to invite them to the channel): "Resolved — your PR was reverted because [specific error]. Here's the revert PR: [link]. No further action needed from you right now."
2. Keep it factual, no blame — the incident channel is the right venue because the exchange is captured for the post-mortem
3. If the author is unavailable, tag their squad lead in the same channel

> 📝 **Note:** Think proactively about any people that may be affected by the incident.  Reach out to them with updates as needed.  Invite them to the channel and ask them to join so you can update them there and it will be recorded.

---

## 5️⃣ Step 5: File follow-up tickets

> 📝 **Note:** Don't let stopgap solutions implemented in the heat of the moment go untracked. Forgotten temporary fixes can become ticking time bombs.

This is about tracking the work that remains including:
- a more permanent / better fix
- safeguards to prevent a recurrence
- any non-code fixes such as data cleanup, infrastructure & configuration changes, etc.
- emergency config changes or changes made via console / cli that need to be re-implemented in a permanent way

### For code revert incidents

1. Open a Jira ticket to re-introduce the reverted code with the bug fixed
2. Include: the original PR link, the revert PR link, root cause description, and what the fix needs to address
3. Assign it to the PR author or their squad

### For database incidents

1. Open a Jira ticket for any index, query, or schema change that was a stopgap during the incident
2. Include: which table/query was affected, what was applied during the incident (e.g., killed a query, added an index manually), and whether it's a permanent or temporary fix
3. If db change was created manually, it may need to be put in a migration, for example.

### Important - Alerting and Monitoring Gap Analysis

For every incident, ask these four questions and file a Jira ticket for each gap identified:

| Question | What to look for |
|---|---|
| Could we have caught this sooner? | Missing alert for the error class, missing uptime monitor, no deployment verification check |
| Could we have known the blast radius faster? | No per-endpoint error breakdown, no user impact metric, no traffic dashboard |
| Could we have remediated faster? | No runbook linked from the alert, Gandalf not configured, unclear ownership |
| Could we have prevented it entirely? | Missing test coverage, no staging environment validation, no feature flag |

> The goal: every incident leaves the system better monitored than before it happened. If you close an incident without filing at least one monitoring improvement ticket, you have not finished the job.

---

## 6️⃣ Step 6: Wrap up

- [ ] Rootly incident marked **Resolved** with timeline updated and fix PR linked
- [ ] Resolution posted in the Rootly incident Slack channel (or `#911` if no incident was declared)
- [ ] Squad or code owner notified directly
- [ ] All follow-up Jira tickets filed
- [ ] If a Gandalf rollback was used: confirm CI/CD pipeline re-enabled via `/resume` in Slack

### Post-mortem (SEV-0 required)

- [ ] Write a post-mortem — required for all SEV-0 incidents, recommended for recurring SEV-1s
- [ ] Gather all information about the incident and the resolution
- [ ] Perform and document detailed Root Cause Analysis
- [ ] Include a summary, explanation of root cause, resolution details, the incident timeline, the impact, and any action items
- [ ] Post in Confluence under [2026 Incidents](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6114213907/2026)
- [ ] Complete the post-mortem within 48 hours of the incident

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
