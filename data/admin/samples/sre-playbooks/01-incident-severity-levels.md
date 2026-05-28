# Incident Severity Levels

> **Source:** Google SRE Workbook Ch.9 — adapted for G2. See [Assess Severity](../../operations/assess-severity.md) for G2's current severity system.

## Core Principle

> **Always assume the worst.** If you are unsure whether an incident is SEV-2 or SEV-1, treat it as SEV-1. During an incident is not the time to debate severities — assume the highest and review during the postmortem.

Incidents are classified by severity using "SEV" definitions. Lower numbers = higher urgency. **SEV-1 and SEV-2 are automatically "major incidents"** and require a full Incident Commander response.

---

## Severity Definitions

### SEV-1 — Critical / Public Impact

**Description:** Critical issue that warrants public notification and liaison with executive teams.

**Criteria (any one of):**
- The system is in a critical state actively impacting a **large number of customers**
- Functionality has been severely impaired for a long time, **breaking SLA**
- **Customer data-exposing security vulnerability** has come to attention

**Response:**
- Page an Incident Commander immediately (`/incident page` in Slack)
- Trigger full major incident response process
- Notify internal stakeholders (VP/C-suite)
- Post **public notification** on status page
- Open a war room (Slack channel / Zoom)

**Typical MTTR Target:** < 1 hour

---

### SEV-2 — Critical System Issue

**Description:** Critical system issue actively impacting many customers' ability to use the product.

**Criteria (any one of):**
- Notification pipeline severely impaired
- Incident response functionality (ack, resolve) severely impaired
- Web app unavailable or experiencing severe performance degradation for **most/all users**
- Monitoring of systems for major incident conditions is impaired
- Any event a team member deems necessary of incident response

**Response:**
- Page an Incident Commander (`/incident page` in Slack)
- Trigger major incident response process
- No public notification required unless escalated to SEV-1

**Typical MTTR Target:** < 2 hours

---

> Everything above this line is a **MAJOR INCIDENT** — the full incident response process (IC, Scribe, Comms Lead) must be triggered.

---

### SEV-3 — Stability / Minor Customer Impact

**Description:** Stability or minor customer-impacting issues requiring immediate attention from service owners.

**Criteria (any one of):**
- Partial loss of functionality, not affecting majority of customers
- Something that has **likelihood of becoming SEV-2** if left unresolved
- No redundancy in a service (failure of 1 more node will cause outage)

**Response:**
- High-urgency page to service team
- Work on issue as top priority
- If related to recent deployment, consider rollback
- Monitor for escalation
- Trigger IC process if it escalates

**Typical MTTR Target:** < 4 hours

---

### SEV-4 — Minor Issues

**Description:** Minor issues requiring action, but not affecting customer ability to use the product.

**Criteria (any one of):**
- Performance issues (delays, slowness)
- Individual host failure (one node out of a cluster)
- Delayed job failure (not impacting pipelines)
- Cron failure (not impacting pipelines)

**Response:**
- Low-urgency page to service team
- Work on issue as first priority above normal tasks
- Monitor for escalation

**Typical MTTR Target:** Next business day

---

### SEV-5 — Cosmetic / Non-Impacting

**Description:** Cosmetic issues or bugs not affecting customer ability to use the product.

**Criteria:**
- Bugs not impacting immediate ability to use the system
- UI glitches, minor display errors

**Response:**
- Create a ticket (JIRA/Linear) and assign to owner of affected system
- No paging required

---

## Decision Tree

```
Alert fires
    |
    +-- Are customers actively unable to use core functionality?
    |       +-- YES, majority affected --> SEV-1 or SEV-2
    |       +-- NO --> continue
    |
    +-- Is there partial loss of functionality or a potential SEV-2?
    |       +-- YES --> SEV-3
    |       +-- NO --> continue
    |
    +-- Is there minor performance degradation or isolated failure?
    |       +-- YES --> SEV-4
    |       +-- NO --> SEV-5
    |
    +-- Unsure? --> Assume HIGHER severity. Downgrade later.
```

---

## Customization Guidance

Make your severity definitions **metric-driven** and specific to your organization. Generic definitions like "many customers" should be replaced with measurable thresholds, e.g.:
- SEV-1: > 10% of active users affected, OR revenue impact > $X/minute
- SEV-2: > 1% of active users affected
- SEV-3: < 1% of users affected, OR single-region degradation

---

## References

- Google SRE Workbook Ch.9: https://sre.google/workbook/incident-response/
- Rootly Incident Commander Guide: https://rootly.com/incident-response/incident-commander
