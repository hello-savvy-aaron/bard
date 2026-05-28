# Playbook Best Practices

Research findings from Rootly, Google SRE, Atlassian, and other authoritative sources.

---

## Key Sections to Include

| Section | What to Include |
|---------|----------------|
| **Trigger conditions** | What alert activates this playbook |
| **Impact radius** | Which services/SLOs are affected |
| **Severity classification** | SEV-1/2/3 criteria |
| **Triage & Assessment** | Yes/no questions to determine severity |
| **Communication Plan** | Status page updates, stakeholder notifications, templates |
| **Validation Metrics** | Exact thresholds (e.g., "latency < 200ms") |
| **Diagnostics Layer** | Links to dashboards, recent deployments |

---

## Rootly's 5 A's Framework

| Principle | Description |
|-----------|-------------|
| **Actionable** | Every step should be a command, not a paragraph. Scannable in seconds. |
| **Accessible** | Visible where people work (Slack, Rootly, alerts). Never buried in wikis. |
| **Accurate** | Schedule quarterly reviews. Version control mandatory. |
| **Authoritative** | One clear source of truth. No conflicting documents. |
| **Adaptable** | Evolves with systems. Update after every post-mortem. |

---

## Google SRE Best Practices

- **Playbooks contain high-level instructions** on how to respond to automated alerts
- Explain **severity and impact** of the alert
- Include **debugging suggestions** and possible actions to mitigate and resolve
- **Every alert should have a corresponding playbook entry**
- **Maximum of two incidents per 12-hour shift** - keep paging alerts thoughtful
- All alerts should be **immediately actionable**
- **Practice emergency response** - "Wheel of Misfortune" exercises

---

## Atlassian Best Practices

1. **Pack a jump bag** - Have all tools/credentials ready
2. **Don't run from runbooks** - Use them proactively
3. **Embrace chaos, promote stability** - Stay calm under pressure
4. **Think outside the NOC** - Cross-team coordination
5. **Aggregate, not aggravate** - Consolidate alerts
6. **Knowledge is power** - Document everything
7. **Have alerts for your alerts** - Monitor monitoring systems
8. **Stop the bleeding first** - Prioritize mitigation over root cause
9. **Don't go it alone** - Escalate early
10. **Be transparent** - Clear communication
11. **Learn from failure** - Blameless post-mortems
12. **Find the root cause (there is no root cause!)** - Systemic thinking
13. **Be blameless** - Focus on process, not people

---

## Innovative Ideas

### Automation Layers (incident.io model)

| Layer | Automation |
|-------|------------|
| **Trigger & Triage** | Auto-create incident channel, page right people, set severity |
| **Diagnostics** | Auto-fetch metrics, deployment history, related alerts |
| **Remediation** | Interactive buttons for safe actions with approval gates |

### Human-in-the-Loop Patterns

- **Approval gates** for sensitive actions (e.g., "Scale down production? [Approve/Deny]")
- **Safe action buttons** that junior engineers can execute safely
- **Audit trails** - Log who approved what and when

### Practical Innovations

- **Runbook lifecycle management** with automated quarterly review reminders
- **"Time to assemble" metric** - measure alert-to-team-working time
- **On-call sentiment tracking** via post-incident surveys
- **Service Catalog integration** - connect services to owners, runbooks, dependencies

---

## Metrics to Track

| Metric | Description | Target |
|--------|-------------|--------|
| **MTTD** | Mean Time to Detect | Minimize |
| **MTTA** | Mean Time to Acknowledge | < 5 minutes |
| **MTTR** | Mean Time to Resolve | 30-50% reduction with automation |
| **Pager load** | Incidents per shift | Max 2 per shift (Google SRE) |
| **First-touch resolution** | % resolved by first responder | Maximize |

---

## Quick Wins for Your Playbooks

1. **Add copy-pasteable commands** - Never assume memory works at 3 AM
2. **Include decision trees** - For multi-alert scenarios with different severities
3. **Add warning boxes** - Tradeoffs and dangers to avoid making things worse
4. **Link related alerts/dashboards** - One-click access to context
5. **Add communication templates** - Status page updates, stakeholder notifications
6. **Add validation metrics** - Exact thresholds for "fixed"
7. **Include "examples" section** - Show real runbooks that work
8. **Version control** - Track changes and owners
9. **Quarterly review schedule** - Automated reminders
10. **Connect to automation** - Trigger workflows from alerts

---

## Resources

- [Rootly Playbook Guide](https://rootly.com/blog/incident-response-runbook-template-2025-step-by-step-guide-real-world-examples)
- [Google SRE Workbook (On-Call)](https://sre.google/workbook/on-call/)
- [Google SRE Book](https://sre.google/sre-book/table-of-contents/)
- [Atlassian Incident Response](https://www.atlassian.com/incident-management/incident-response/best-practices)
- [incident.io Automated Runbooks](https://incident.io/blog/automated-runbook-guide)
- [Christian Emmer's Template](https://emmer.dev/blog/an-effective-incident-runbook-template)

---

## Key Distinction

| Term | Focus |
|------|-------|
| **Runbook** | Tactical, step-by-step instructions for fixing a specific technical problem |
| **Playbook** | Strategic, high-level coordination covering roles, communication, escalation |
