# Incident Response Roles

> **Source:** Google SRE Workbook Ch.9 | Rootly Incident Response Guide

## Overview

There are six main roles in incident response. Not every role needs a separate person — scale to incident scope. The IC may hold all undelegated roles by default.

```
                    Incident Commander (IC)
                           |
              +------------+-----------+
           Deputy                 Internal Liaison
              |
     +--------+--------+
  Scribe    SME(s)  Customer Liaison
```

> **Flexibility**: For small incidents, the Deputy may also act as Scribe + Internal Liaison. For large incidents, each role should be its own person.

---

## Incident Commander (IC)

### What
Single source of truth for what is currently happening and what will happen. Highest authority during an incident regardless of normal org rank.

### Responsibilities

**Preparation:**
- Set up communications channels for major incidents
- Funnel responders to those channels when an incident occurs
- Train team members on communication during major incidents

**During incident:**
- Get everyone on the same communication channel
- Collect status from each service/team (CAN reports)
- Collect proposed repair actions, recommend which to take
- **Delegate ALL repair actions** — IC does NOT investigate, check graphs, or touch production
- Be the single authority on system status

**Communication:**
- Remind Customer Liaison to draft external comms
- Review and approve draft external comms before posting
- Ask for strong objections before proceeding (not full consensus)
- If Customer Liaison unavailable, delegate someone to post publicly

**Post-incident:**
- Create postmortem template immediately after incident while details are fresh
- Assign postmortem owner
- Work with Team Leads/Managers on scheduling preventive actions

### Key Phrases
```
"This is [NAME], I am the Incident Commander for this call."
"[NAME], please investigate [ISSUE]. I'll come back to you in [N] minutes. Understood?"
"Are there any strong objections to this plan?"
"I am handing over command to [NAME]."
```

### IC Does NOT
- Investigate root cause or check metrics themselves
- Touch production systems
- Get bogged down in technical details — that's what SMEs are for
- Allow severity debates on the call

---

## Deputy

### What
Direct IC support. Not a shadow — actively works tasks. Must be IC-qualified.

### Responsibilities
1. Brings issues to IC attention (timers, missed roll-call items)
2. **Hot standby**: ready to assume IC role at any time
3. Manages incident call; can remove disruptive participants on IC instruction

### Requirements
- Must complete IC training (can take command at any moment)
- Tracks all open timers assigned by IC
- Circles back on any open questions IC set

---

## Scribe

### What
Documents the incident timeline in real-time.

### Responsibilities
1. Ensure the incident call is being recorded
2. Post to Slack: IC name, Deputy name, Scribe name at call start
3. Log in real-time:
   - Key actions as taken: `"prod-server-387723 being restarted to clear stuck lock"`
   - Status reports from IC: `"SEV-1, service A not processing events due to X, next check-in in 3 min"`
   - Key callouts: `"Note: (Bob) We need a better way to detect stuck locks"`
4. Add `TODO` markers for follow-up items

### Who
Anyone on the call; typically the Deputy. IC assigns at call start.

---

## Subject Matter Expert (SME) / Resolver

### What
Domain expert or designated owner of an affected component or service.

### Responsibilities
1. Diagnose common problems with the service
2. Rapidly implement fixes as directed by IC
3. Communicate using **CAN Report** format:
   - **C**ondition: What is the current state of the service?
   - **A**ctions: What actions need to be taken?
   - **N**eeds: What support is needed to act?

### Key Behavior
- Never act on production without IC direction
- Give IC a time estimate before investigating: "I need 5 minutes to check the logs"
- If unsure of cause, say so clearly and commit to an update time

---

## Customer Liaison

### What
Manages all external and public communications during an incident.

### Responsibilities
1. Draft external comms (status page, social, email) from templates when needed
2. Get IC approval before posting anything externally
3. Regularly report customer impact count to IC (include specific customer examples)
4. Post all public-facing messages once IC approves
5. Remove any investigative holding messages once confirmed false alarm
6. Send customers the postmortem external summary after incident closes

### Who
Customer Support team member.

---

## Internal Liaison

### What
Manages internal stakeholder communication and mobilizes additional responders.

### Responsibilities
1. Page SMEs and other on-calls as instructed by IC
2. Notify internal teams (Finance, Legal, Marketing) as instructed by IC
3. Post executive summary to `#executive-summary-updates` every ~30 minutes
4. Answer stakeholder questions off the main call (keeps main call focused)

---

## RACI Summary

| Activity | IC | Deputy | Scribe | SME | Cust Liaison | Int Liaison |
|----------|----|----|----|----|----|----|
| Declare incident severity | **R/A** | C | I | C | I | I |
| Direct repair actions | **R/A** | | | I | | |
| Execute repair actions | | | | **R** | | |
| Real-time timeline | I | | **R/A** | I | | |
| External comms | A | | | | **R** | |
| Executive updates | I | | | | | **R** |
| Escalation/paging | I | I | | | | **R** |
| Postmortem creation | **R/A** | | | | | |

---

## Incident Complexity Scaling

| Incident Size | Roles Typically Filled |
|---|---|
| **Small** (1-3 people) | IC = Deputy = Scribe; 1 SME; no liaisons |
| **Medium** (3-8 people) | IC + Deputy + Scribe; 2-3 SMEs; Customer Liaison |
| **Large** (8+ people) | All 6 roles filled; multiple SME sub-teams; sub-team leads |
| **Complex/Multi-day** | Full structure + Planning Lead + multiple IC shifts with handoffs |

---

## References

- Google SRE Workbook Ch.9: https://sre.google/workbook/incident-response/
- Rootly IC Guide: https://rootly.com/incident-response/incident-commander
- Rootly Team Roles: https://rootly.com/incident-response/team-roles
