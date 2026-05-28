---
source_incident: ""
source_title: "IC Prerequisites"
generated: 2026-03-28
last_updated: 2026-04-01
confluence_page_id: "6122405889"
version: "0.2"
owner: "Platform"
last_verified: 2026-04-01
---

# IC Prerequisites

---

## Is this playbook for you?

This playbook is for engineers preparing to take on the Incident Commander (IC) role for the first time or verifying their readiness before an on-call rotation.

You might be here because:

- You're about to start your first IC rotation and want to confirm you're ready
- Another playbook directed you here to verify prerequisites before a live incident

> 💡 **Key info:** Showing up without the right access or tooling during a live incident wastes critical time. Resolve every gap on this list **before** your rotation starts.

---

## Access & Accounts

Confirm you have all of the following before going on-call:

- **[Argo CD](https://argocd.tools.g2.com/applications)** — Read access minimum; can view app sync status and recent deploys
- **[Argo Workflows](https://argowf.production.g2.com/workflows)** — Read access minimum; can view workflows
- **[Cloudflare](https://dash.cloudflare.com)** — Access to view http requests and waf rules
- **[Coralogix](https://g2.app.coralogix.us/#/query-new/archive-logs)** — Can query logs across all environments
- **[Github](https://github.com/g2crowd/configuration)** - Including access to configuration repo
- **[Metabase](https://metrics.g2.com)** - Access to Admin database for ue, and ability to run queries
- **[New Relic](https://one.newrelic.com/errors-inbox)** — Login working, access to APM, Infrastructure, and Dashboards (account 159614)
- **[Prometheus](https://prometheus.tools.g2.com)** — Access to view alerts
- **[Rootly](https://rootly.com/account/incidents)** — Full member access; can create, update, and resolve incidents; on-call schedule visible; can acknowledge, escalate, and resolve pages
- **[Sidekiq](https://admin.g2.com/admin/login)** - login working, access to view queues and jobs
- **[Uptime Kuma](https://status.g2.com/dashboard)** - login working, access to view monitor details and status
- **Slack** — Member of`#911`, #devs, plus all monitoring and deployment channels

---

## Knowledge Baseline

- Be familiar with the lifecycle and requirements of a Rootly incident
- Understand G2's deployment pipeline: PR → merge → GitHub Actions → ArgoCD sync → live in production
- Know the escalation path: on-call SRE → team lead → devs
- Understand G2's severity definitions (SEV-0 through SEV-3) and when to declare a Rootly incident vs. open a Support case

---

## Dry Run Checklist

Before your first real IC rotation, complete all of the following:

1. Shadow at least one live incident with an experienced IC
  - note live incidents are rare.  may wish to practice on some SEV-1s from Support team
2. Run through several past incident in Rootly end-to-end (read the timeline, RCA, and action items)

> ⚠️ **Warning:** If any of the above is incomplete, fix it before your rotation starts — not during a live incident.

---

## Reference

### Incident Management

| Item | Value |
|---|---|
| Rootly | Slack — `/rootly` commands |
| Rootly (web) | https://rootly.com/account |
| Rootly IC Guide | https://rootly.com/incident-response/incident-commander |
| Rootly Team Roles | https://rootly.com/incident-response/team-roles |
| Declare incident | `/incident new` in Slack |
| Page IC | `/incident page` in Slack |
| Incident list | `/incident list` in Slack |
| Mark mitigated | `/rootly incidents mitigate` |
| Mark resolved | `/rootly incidents resolve` |
| Auto-escalation | Fires at **5 minutes** if no coordinator assigned → pages platform lead, then all devs
| Incident channel naming | `#911-[title]` — auto-created by Rootly, link posted in `#911`, auto-archives 1 week after closure |

### Slack Channels

| Channel | Purpose |
|---|---|
| `#911` | Incident announcements and alert-only threads — not for active incident discussion |
| `#platform-architecture` | Escalate to platform team
| `#devs` | Engineering escalation |
| `#sev1-bug-hub` | SEV-1 coordination hub - owned by support team |
| `#ds-observability` | Data Science alerting and escalation |

### Jira & Internal Docs

| Item | URL |
|---|---|
| Severity definitions | [FY26 Bug Fix and Response Process Framework](https://g2crowd.atlassian.net/wiki/spaces/CustomerSupport/pages/4486627332) |
| Squad ownership search | [FY27 Squad List](https://g2crowd.atlassian.net/wiki/x/BgDhSQE) |

### Tooling & Gandalf

| Item | Value |
|---|---|
| Gandalf `/rollback` access | Engineers Slack usergroup |
| Gandalf `/resume` | Re-enables CI/CD pipeline after rollback |

### MCP Servers

| MCP | Setup Playbook |
|---|---|
| New Relic MCP | [New Relic MCP Setup](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6041862150/New+Relic+MCP+Setup) |
| Coralogix MCP | [Coralogix MCP Setup](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122471425/Coralogix+MCP+Setup) |
| Metabase MCP | [Metabase MCP Setup](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122307623/Metabase+MCP+Setup) |

### MCP Documentation

| Item | URL |
|---|---|
| Claude Code MCP docs | https://docs.anthropic.com/en/docs/claude-code/mcp |
| OpenCode MCP docs | https://opencode.ai/docs/mcp-servers/ |
| Claude Desktop MCP docs | https://modelcontextprotocol.io/quickstart/user |
| New Relic MCP overview | https://docs.newrelic.com/docs/agentic-ai/mcp-integration/mcp-integration-intro/ |
| New Relic MCP setup guide | https://docs.newrelic.com/docs/agentic-ai/mcp-integration/set-up-mcp/ |
| New Relic MCP troubleshooting | https://docs.newrelic.com/docs/agentic-ai/mcp-integration/troubleshoot-mcp/ |
| Metabase MCP GitHub | https://github.com/CognitionAI/metabase-mcp-server |
| Metabase MCP npm | https://www.npmjs.com/package/@cognitionai/metabase-mcp-server |

### SRE Reference Material

| Resource | URL |
|---|---|
| Google SRE Workbook Ch.8 (On-Call) | https://sre.google/workbook/on-call/ |
| Google SRE Workbook Ch.9 (Incident Response) | https://sre.google/workbook/incident-response/ |
| Google SRE Book Ch.11 "Being On-Call" | https://sre.google/sre-book/being-on-call/ |
| Rootly On-Call | https://rootly.com/on-call |
| Christian Emmer — Runbook Template | https://emmer.dev/blog/an-effective-incident-runbook-template/ |
| Webalert — Runbook Guide | https://web-alert.io/blog/incident-runbook-template-response-guide |
| SolarWinds — Runbook Template | https://www.solarwinds.com/sre-best-practices/runbook-template |
| m-d-johnson/runbook (GitHub) | https://github.com/m-d-johnson/runbook |

### Related Playbooks

| Playbook | Path |
|---|---|
| Incident Commander | [Incident Commander](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6121390117/Incident+Commander) |
| Assess Severity | [Assess Severity](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122307596/Assess+Severity) |
| Engage Support | [Engage Support](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122078231/Engage+Support) |
| Incident Resolution | [Incident Resolution](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6121947153/Incident+Resolution) |
| Monitor Deployment | [Monitor Deployment](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6078660621/Monitor+Deployment) |
| Broken Code | [Broken Code](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6116081666/Broken+Code) |
| Database Degradation | [Database Degradation](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6097109007/Database+Degradation) |
| Uptime Kuma Alert | [Uptime Kuma Alert](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6097338384/Uptime+Kuma+Alert) |
| Argo Workflow Failed | [Argo Workflow](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6098124835/Argo+Workflow) |