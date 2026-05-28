# On-Call Guide

> **Source:** Google SRE Workbook Ch.8 (https://sre.google/workbook/on-call/)

## What Is On-Call?

Being on-call means you are reachable at any time to investigate and fix issues for the services you own. You will be expected to respond even at 2 AM. In return, this work should be compensated (time-off-in-lieu or cash).

---

## On-Call Staffing Standards (Google SRE)

| Metric | Standard |
|--------|----------|
| Max % time on operational work | 50% |
| Max % time on-call (of total) | 25% |
| Max incidents per 12-hour shift | 2 |
| Min engineers for 24/7 single-site rotation | 8 |
| Min engineers per site (multi-site) | 6 |

---

## Response Time Standards

| Incident Type | Response Time | Constraint |
|---|---|---|
| User-facing / revenue-critical outage | 5 minutes | Must be within reach of laptop at all times |
| Batch processing stuck / degraded service | 30 minutes | Can run short errands |
| Pre-launch backup failure | Ticket (next business day) | None |

---

## On-Call Responsibilities

### 1. Prepare
- Laptop + internet always available (office, home, MiFi, phone tether)
- Have a way to charge your MiFi
- Team alert escalation: **5 minutes** — stagger push → SMS → phone accordingly
  - Rootly pages must bypass "Do Not Disturb" — configure this in your phone settings before your first rotation
- Local dev env set up, credentials current, repos cloned and working
- Know your upcoming on-call windows; arrange swaps for travel/vacation in advance

### 2. Triage
- Acknowledge alerts and determine urgency:
  - **Production on fire / security alert** → act immediately or escalate
  - **High watermark but stable trend** → snooze to business hours + create ticket
- Check Slack for announced activity that may explain alerts
- Is this your domain? If not → escalate to owning team

### 3. Fix
- You are empowered to act on any problem
- Escalate if: (a) cause not found in reasonable time, (b) service is unfamiliar
- Non-time-sensitive → create JIRA ticket with appropriate severity
- **"Never hesitate to escalate"** — no shame in asking for help

### 4. Improve
- Recurring issue → open improvement/automation ticket
- Missing documentation → write it; update the runbook
- Noisy alerts → tune thresholds; add to backlog

### 5. Support
- End-of-shift: brief successor on unresolved issues and anything to watch
- If your work will cause pages → notify on-call and schedule an override for yourself

---

## On-Call Shift Start Checklist

```
[ ] Read handoff email/note from previous on-call
[ ] Review any open incidents or ongoing issues
[ ] Check current alert noise (if high, take action before shift ends)
[ ] Verify escalation paths are current
[ ] Confirm playbooks are up to date for known alert types
[ ] Know who the secondary/backup on-call is
[ ] Verify paging device is charged and authenticated
[ ] Confirm credentials for production systems are working
```

---

## On-Call Shift End Checklist

```
[ ] Write handoff to next on-call covering:
    - Open incidents (status, owner, what's been tried)
    - Notable alerts that fired (with context)
    - Anything they should watch for
    - Playbooks that need updating
[ ] File postmortems or follow-up bugs for significant incidents
[ ] Update runbooks with fresh knowledge from this shift
[ ] Confirm next on-call is aware and ready
```

---

## Pager Load Health Thresholds

| State | Incidents/Shift | Action |
|-------|----------------|--------|
| Healthy | ≤2 per 12-hour shift | Normal |
| Warning | 3–4 per shift | Investigate root causes; reduce noise |
| Overload | ≥5 per shift | Corrective action required |
| Crisis | >33% of shifts exceed budget | Escalate to management immediately |

### Root Causes of High Pager Load

**Production bugs:**
- Existing bugs in production
- New bugs being introduced (inadequate testing / canarying)
- Identification delay (poor logging, no playbooks)
- Mitigation delay (no automation, missing rollback tooling)

**Alerting problems:**
- Wrong thresholds (too sensitive or too loose)
- Alerts not symptom-based (fires even when no user impact)
- SLO misalignment with dependencies

**Human processes:**
- Poor follow-up rigor (incidents repeat because they're never fully fixed)
- Manual production changes without automation
- No toil tracking or improvement cycle

---

## Alert Quality Rules (Every Alert Must Pass)

```
[ ] Alert is actionable — requires human decision, not just "FYI"
[ ] Alert is symptom-based — fires when customers are actually affected
[ ] Alert links to a runbook with steps
[ ] Alert has defined escalation path
[ ] Non-actionable conditions → ticket or email, NOT a page
[ ] Deterministic repeated fix → automate it, don't keep paging humans
```

---

## On-Call Scheduling Best Practices (Google + PagerDuty)

- **Always have a backup schedule** — two people on-call simultaneously removes single-point-of-failure
- Backup shift should start right after primary shift (preserves context handoff)
- Third level should page the **entire team** (rare failsafe)
- **Team managers should be in normal rotation** — builds empathy and understanding
- New team members should **shadow on-call** for first few weeks (read-only, get all alerts)
- Escalation timeout: **5 minutes** (if unreachable in 5min, they can't respond effectively)

---

## On-Call Training Checklist (New Engineers)

Before going primary on-call, an engineer should demonstrate ability to:

```
[ ] Administer production jobs
[ ] Understand debugging info (logs, metrics, traces)
[ ] Drain traffic away from a cluster
[ ] Roll back a bad software push
[ ] Block or rate-limit unwanted traffic
[ ] Bring up additional serving capacity
[ ] Use monitoring systems (alerting and dashboards)
[ ] Describe service architecture, components, and dependencies
[ ] Complete Wheel of Misfortune exercises on 3+ historical incidents
[ ] Shadow at least one on-call shift before going primary
```

---

## Wheel of Misfortune (On-Call Training Exercise)

A role-playing exercise where one engineer plays the on-call and others facilitate a re-enacted past incident. Builds muscle memory and debugging confidence without production consequences.

**How to run it:**
1. Pick a real past incident from a postmortem
2. Designate one engineer as the "on-call"
3. Present the initial alert conditions (what they would see at alert time)
4. On-call works through diagnosis while team observes and provides context on request
5. Debrief: what worked, what was different from how it actually played out, what playbook gaps were revealed
6. Update runbooks with findings

**Frequency:** Quarterly or after significant incidents.

---

## Toil vs. Operational Work

| Category | Description | Action |
|---|---|---|
| **On-call** | Responding to alerts, incidents | Capped at 25% of work time |
| **Toil** | Manual, repetitive, automatable ops work | Cap at 50% combined with on-call |
| **Projects** | Engineering work with lasting value | Minimum 50% of work time |

If operational work consistently exceeds 50%:
1. Escalate to management with data
2. Treat toil reduction as a dedicated project
3. Consider temporarily returning pager to dev team

---

## Quick Decision Tree: What Do I Do With This Alert?

```
Alert fires
    |
    +-- Is this actionable (requires human decision)?
    |     NO  --> Convert to ticket or suppress; do not page
    |     YES --> continue
    |
    +-- Does it require response in < 5 minutes?
    |     YES --> High-urgency page (SEV-1/2)
    |     NO  --> continue
    |
    +-- Does it require response in < 30 minutes?
    |     YES --> Page with appropriate urgency
    |     NO  --> Ticket for next business day
    |
    +-- Same alert firing > 2x/week with same fix?
          YES --> Open automation ticket; this is toil
```

---

## References

- Google SRE Workbook Ch.8: https://sre.google/workbook/on-call/
- Google SRE Book Ch.11 "Being On-Call": https://sre.google/sre-book/being-on-call/
- Rootly On-Call: https://rootly.com/on-call
