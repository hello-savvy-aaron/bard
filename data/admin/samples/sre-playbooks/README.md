# SRE Playbooks — Admin Reference

This folder contains SRE playbook best practices, templates, and examples compiled from 10+ industry sources.

## Sources

| # | Source | URL |
|---|--------|-----|
| 1 | Google SRE Workbook | https://sre.google/workbook/ |
| 2 | PagerDuty Incident Response | https://response.pagerduty.com |
| 3 | PagerDuty Postmortem Guide | https://postmortems.pagerduty.com |
| 4 | Christian Emmer — Effective Incident Runbook Template | https://emmer.dev/blog/an-effective-incident-runbook-template/ |
| 5 | Webalert — How to Write an Incident Runbook That Works | https://web-alert.io/blog/incident-runbook-template-response-guide |
| 6 | SolarWinds SRE Best Practices | https://www.solarwinds.com/sre-best-practices/runbook-template |
| 7 | Rootly — Incident Response Runbooks | https://rootly.com/blog/incident-response-runbook-template-2025 |
| 8 | Spike.sh — Blameless Postmortem Guide | https://spike.sh/blog/how-to-run-blameless-postmortem/ |
| 9 | OneUptime — How to Build Incident Response Playbooks | https://oneuptime.com/blog/post/2026-01-27-incident-response-playbooks/ |
| 10 | Scoutflo SRE Playbooks (GitHub) | https://github.com/Scoutflo/Scoutflo-SRE-Playbooks |
| 11 | Incop.ai — On-Call Runbook Best Practices | https://incop.ai/blog/on-call-runbook-best-practices |

## Contents

```
admin/sre-playbooks/
├── README.md                          ← this file
├── 01-incident-severity-levels.md     ← SEV1-SEV5 definitions (PagerDuty)
├── 02-incident-response-roles.md      ← IC, Deputy, Scribe, SME, Liaisons
├── 03-on-call-guide.md                ← On-call responsibilities & best practices
├── 04-runbook-template.md             ← Master runbook template (multi-source)
├── 05-postmortem-template.md          ← Blameless post-mortem template
├── 06-runbook-examples.md             ← Real-world runbook examples by scenario
├── 07-incident-response-playbook.md   ← Full incident lifecycle playbook
├── 08-google-sre-principles.md        ← Google SRE foundational principles
├── 09-slo-error-budget-policy.md      ← SLO + Error Budget frameworks
└── 10-sre-anti-patterns.md            ← Common SRE anti-patterns to avoid
```

## Quick Reference

- **Alert fires at 3 AM** → Start at [`04-runbook-template.md`](./04-runbook-template.md)
- **Incident declared** → See [`07-incident-response-playbook.md`](./07-incident-response-playbook.md)
- **Unsure of severity** → See [`01-incident-severity-levels.md`](./01-incident-severity-levels.md)
- **Need to assign roles** → See [`02-incident-response-roles.md`](./02-incident-response-roles.md)
- **Incident resolved, write postmortem** → See [`05-postmortem-template.md`](./05-postmortem-template.md)
