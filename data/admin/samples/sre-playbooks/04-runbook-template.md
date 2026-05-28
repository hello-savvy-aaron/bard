# Runbook Template

> **Sources:** Christian Emmer (emmer.dev) | Webalert (web-alert.io) | SolarWinds SRE Best Practices | Google SRE Workbook Ch.8

A runbook is a documented procedure for handling a specific operational scenario. It answers: "When X happens, do Y."

## The Five A's (Quality Standard)

Every runbook must be:
- **Actionable** — step-by-step commands, not vague advice
- **Accessible** — linked directly from alert notifications
- **Accurate** — updated after every incident that reveals gaps
- **Authoritative** — single source of truth; no conflicting documents
- **Adaptable** — easy to update as systems change

> Google estimates runbooks produce roughly a **3x improvement in MTTR** compared to "winging it."

---

## Master Runbook Template

```
---
title: [Alert Name or Scenario Title]
owner: [Team Name]
last_verified: YYYY-MM-DD
severity: P1 / P2 / P3
related_alerts: [Alert name(s) that link here]
---
```

### Header

- **Title:** Clear description of the scenario (e.g., "Database Connection Pool Exhausted")
- **Severity:** Expected incident severity when this fires
- **Owner:** Team responsible for maintaining this runbook
- **Last Verified:** Date the runbook was last tested or confirmed accurate
- **Related Alerts:** Which monitoring alerts should link to this runbook

---

### Section 1: Summary of the Situation

Help the responder quickly understand *what* is happening — not necessarily the "why" yet.

Write 1-2 plain English sentences summarizing the situation.

- Related alerts: [link(s)]
- Related metrics dashboards: [link(s)]
- Related SLOs at risk: [link(s)]

---

### Section 2: Triage and Severity Assessment

Goals:
1. Help the responder understand what is happening so it can be mitigated
2. Measure impact on external customers (for communications)
3. Measure impact on internal teams (for escalation)

**Impact questions:**
- How many users are affected?
- Which services or features are impacted?
- Is data at risk?
- What is the approximate revenue impact per minute?

**Triage steps (ordered):**

1. [Investigation step one — exact command or dashboard check]
2. [Investigation step two]
3. [Investigation step three]

---

### Section 3: Mitigating the Immediate Issue

Goal: Stop the bleeding. Fix the immediate problem so you can go back to sleep.

For each root cause identified in triage, include corresponding mitigation steps.

**Steps (ordered):**

1. [Action step one — include exact commands]
2. [Action step two]
3. [Action step three]

> WARNING: Mark any destructive or irreversible steps clearly.
> Example: "WARNING: This command will restart the production database. All active connections will be dropped."

---

### Section 4: Validating Health and Stability

Indicators that health has been restored:

- [ ] [Indicator one — e.g., error rate below 0.1% for 5 minutes]
- [ ] [Indicator two — e.g., p99 latency below 200ms]
- [ ] [Indicator three — e.g., all pods in Running state]

---

### Section 5: Remediation and Cleanup

Steps to take after mitigation, during normal working hours:

1. [Revert any temporary hotfixes made during mitigation]
2. [Address any corrupted data or statistics]
3. [Audit other services for similar risks]

---

### Section 6: Escalation

When and how to escalate:

- If diagnostic steps do not identify the cause within **15 minutes** → escalate to [team/person]
- If the fix requires access you do not have → contact [person/team]
- If user impact exceeds [threshold] → trigger full incident response (`/incident new` in Slack)

---

### Section 7: Post-Incident

- [ ] Link to post-mortem template (see `05-postmortem-template.md`)
- [ ] Update this runbook if any steps were wrong or missing
- [ ] File follow-up tickets for permanent fixes

---

## Writing Best Practices

### Use exact commands, not descriptions

BAD: "Check the database connection count."

GOOD: "Run `SELECT count(*) FROM pg_stat_activity WHERE state = 'active';` on the primary database. If count exceeds 90, proceed to resolution step 1."

### Include expected output

After each diagnostic command, note what "normal" and "abnormal" results look like. The person running this at 3 AM may not know the baseline.

### Mark dangerous steps

```
WARNING: This command will restart the production database.
All active connections will be dropped.
Only proceed if resolution steps 1-3 have failed.
```

### Keep steps sequential

Do not write branching decision trees in a single runbook. Write a linear sequence. If the diagnosis branches significantly, create separate runbooks for each branch and link between them.

### Link to everything

Every tool reference should include a direct URL. Every credential reference should link to the secrets manager. Every dashboard mention should include the exact URL with filters pre-applied.

### Write for the newest team member

The person using this runbook might be a new hire on their first on-call shift. Do not assume knowledge of internal systems, shortcuts, or tribal knowledge.

---

## Escalation Timeout Policy (from m-d-johnson/runbook)

| Elapsed Time | Action |
|-------------|--------|
| 15 minutes | If cause not identified, page second engineer from owning team |
| 30 minutes | If not mitigated, escalate to domain lead |
| 60 minutes | If not resolved, escalate to engineering leadership |

---

## Connecting Runbooks to Alerts

The highest-value runbooks are linked directly from alert notifications.

**Implementation:**
1. For each monitoring alert, write a corresponding runbook
2. Include the runbook URL in the alert notification template
3. When the alert fires, the notification contains a direct link to the procedure

**Which alerts need runbooks first? (priority order)**
1. Alerts that fire most often
2. Alerts that wake people up (high severity)
3. Alerts where the resolution is not obvious
4. Alerts that new team members are likely to handle

---

## Runbook Maintenance

### Review triggers
Update runbooks when:
- An incident reveals the runbook was incomplete or wrong
- Infrastructure or architecture changes
- A new team member follows the runbook and finds issues
- Quarterly review cycle

### Ownership
Assign each runbook to a **team**, not a person. Teams persist; individuals leave.

### Version and date
Always include a "last verified" date. If a runbook has not been verified in 6+ months, treat it as potentially outdated before trusting it during an incident.

---

## Runbook Examples by Scenario

### Example: High Error Rate on API

**Symptoms:** Alert for >5% 5xx error rate on API endpoints.

**Triage:**
1. Open API dashboard — check which endpoints have elevated errors
2. Check recent deployments — was anything deployed in the last 30 minutes?
3. Check downstream dependencies — are database, cache, or third-party APIs healthy?
4. Check application logs for the most common error type

**Resolution:**
- If caused by recent deployment: roll back to previous version
- If caused by dependency failure: check dependency status, enable circuit breaker if available
- If caused by traffic spike: verify auto-scaling, consider temporary rate limiting

### Example: SSL Certificate Expiring

**Symptoms:** Alert for SSL certificate expiring within 7 days.

**Triage:**
1. Confirm which domain and certificate are affected
2. Check if auto-renewal is configured
3. Check renewal logs for errors

**Resolution:**
1. If auto-renewal failed: manually trigger renewal via certificate manager
2. If certificate is managed externally: contact the certificate provider
3. Verify renewed certificate is serving correctly from all regions

### Example: Scheduled Job Missed

**Symptoms:** Heartbeat monitoring alert — expected signal not received.

**Triage:**
1. Check if the job scheduler is running
2. Check job logs for errors or timeouts
3. Check if the job completed but failed to send the heartbeat signal
4. Check resource availability (disk space, memory, queue depth)

**Resolution:**
1. If scheduler stopped: restart the scheduler service
2. If job timed out: investigate data volume or resource constraints
3. Manually trigger the missed job if safe and idempotent

---

## References

- Christian Emmer: https://emmer.dev/blog/an-effective-incident-runbook-template/
- Webalert Runbook Guide: https://web-alert.io/blog/incident-runbook-template-response-guide
- SolarWinds: https://www.solarwinds.com/sre-best-practices/runbook-template
- Google SRE Workbook Ch.8: https://sre.google/workbook/on-call/
- m-d-johnson/runbook (GitHub): https://github.com/m-d-johnson/runbook
