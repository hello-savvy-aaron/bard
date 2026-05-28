---
source_incident: ""
source_title: "Triage Troubleshooting"
generated: 2026-03-31
last_updated: 2026-04-01
confluence_page_id: "6097895454"
version: "0.2"
owner: "Platform"
last_verified: 2026-04-01
---

# Triage Troubleshooting

A consolidated index of every investigation and troubleshooting step across all playbooks.

---

## Investigation Methods by Source

| # | Tool / Method | What you find | Source Playbook |
|---|---|---|---|
| 1 | **Uptime Kuma dashboard** — scan all monitors for red; click red monitor for detail; click URL to verify in browser | Which endpoints are down and since when | Uptime Kuma Alert |
| 2 | **New Relic APM → Summary** — look for response time spike | Service-level degradation vs. baseline | Database Degradation, DDoS |
| 3 | **New Relic APM → Transactions tab** — sort by most time consuming | Slowest query or endpoint; bottleneck identification | Database Degradation |
| 4 | **New Relic APM → Databases tab** — sort by most time consuming | Exact query and database bottleneck | Database Degradation |
| 5 | **New Relic Errors Inbox → Group errors tab** — look for error spike; click deployment marker for commit SHA, author, timestamp | Whether error spike correlates with a specific deploy | Broken Code, Monitor Deployment |
| 6 | **New Relic NRQL** — `SELECT count(*) FROM TransactionError WHERE appName = '<APP_NAME>' SINCE 30 minutes ago COMPARE WITH 1 hour ago` | Error count before vs. after deploy | Broken Code |
| 7 | **New Relic NRQL** — `SELECT count(*) FROM TransactionError WHERE appName = '<APP_NAME>' SINCE 30 minutes ago FACET error.class LIMIT 20` | New error classes introduced by deploy (e.g., `NoMethodError`, `KeyError`) | Broken Code |
| 8 | **New Relic Errors Inbox** — watch for spikes correlated with deployment timestamp | Regressions from a deploy; new error classes | Monitor Deployment |
| 9 | **New Relic Transactions** — compare response times before and after deployment | Slowdowns on affected routes | Monitor Deployment |
| 10 | **New Relic MCP** — ask agent to find deployment marker, check for error regressions, check for slow transactions | Fastest AI-assisted deployment regression check | Monitor Deployment |
| 11 | **New Relic APM → Change Tracking** — most recent deployment entry | Confirm deployment is live in production | Monitor Deployment |
| 12 | **Coralogix MCP** — provide namespace, workflow name, and failure time window | Pod logs and controller logs after pod is cleaned up | Argo Workflow |
| 13 | **Coralogix DataPrime (pod logs)** — `source logs \| filter $l.applicationname == '<namespace>' \| filter $l.subsystemname == 'integration' \| filter $d.logRecord.body ~ '<workflow-name>'` | Application container output from failed workflow pod | Argo Workflow |
| 14 | **Coralogix DataPrime (controller logs)** — `source logs \| filter $l.applicationname == 'argo-workflows' \| filter $l.subsystemname == 'workflow-controller' \| filter $d.logRecord.body ~ '<workflow-name>'` | Phase transitions, exit codes from Argo controller | Argo Workflow |
| 15 | **Coralogix** — filter by application (typically `ue`); look for `PG::QueryCanceled`, `ActiveRecord::ConnectionTimeoutError` | Timeout errors and slow query warnings from the app layer | Database Degradation |
| 16 | **Argo Workflows UI** — `argowf.<environment>.g2.com/workflows`; click workflow for `.status.phase` and `.status.nodes[].message` | Overall result (`Failed`/`Error`), per-step phase, error message | Argo Workflow |
| 17 | **Argo Workflows UI** — `argowf.<environment>.g2.com/workflows`; check PHASE column for `Failed`/`Error` | Workflow phase and status | Argo Workflow |
| 18 | **Metabase (web UI)** — `metrics.g2.com` → SQL editor; query the reader replica | Database-level query analysis: missing index, long-running queries, vacuum status | Database Degradation |
| 19 | **Metabase MCP** — connect and ask agent to run queries iteratively | Iterative DB investigation without writing raw SQL | Database Degradation |
| 20 | **PostgreSQL: `pg_stat_activity`** — identify long-running queries; escalate to infrastructure before taking action | Long-running queries currently active | Database Degradation |
| 21 | **PostgreSQL: `EXPLAIN ANALYZE`** — `EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT) SELECT ...` | Query plan; look for sequential scans, high cost, nested loops, N+1, missing rows estimate | Database Degradation |
| 22 | **PostgreSQL: `pg_stat_user_tables`** — `SELECT schemaname, relname, last_autovacuum, last_autoanalyze FROM pg_stat_user_tables ORDER BY last_autovacuum DESC NULLS LAST` | Vacuum status; identify tables that haven't been vacuumed | Database Degradation |
| 23 | **Cloudflare dashboard → Analytics → Traffic** — look for request volume anomalies, high challenge/block rates in Firewall Events | DDoS traffic patterns; blocked/challenged request volume | DDoS |
| 24 | **Cloudflare Firewall Events** — spike in blocked/challenged requests; source IP/ASN distribution; URI patterns; challenge solve rate | Attack signatures and source identification | DDoS |
| 25 | **Cloudflare Status** — `cloudflarestatus.com` | Rule out Cloudflare service disruption as root cause | DDoS |
| 26 | **AWS Health Dashboard** — `health.aws.amazon.com` | Rule out AWS service disruption as root cause | DDoS |
| 27 | **ALB Access Logs** — request counts, 4xx/5xx distribution, target response times (S3 bucket; query via Athena at high volume) | Layer 4/7 attack patterns not visible in Cloudflare | DDoS |
| 28 | **ArgoCD** — Check pod events and status in ArgoCD UI | OOMKills, pod restarts, pending pods during traffic incident | DDoS |
| 29 | **ArgoCD** — check app sync status and recent deploys | Rule out recent deploy as root cause of any incident | DDoS, General |
| 30 | **GitHub Actions** — find workflow run triggered by merge; watch job steps; green checkmark on deploy job confirms artifact pushed | Confirm pipeline succeeded (not that app is healthy) | Monitor Deployment |
| 31 | **GitHub (`gh run watch`)** — CLI alternative to watch most recent run | Quick CLI deploy status check | Monitor Deployment |
| 32 | **Slack deployment notification** — watch for notification in `#<application>-production-deployments` | Confirm deployment is live in production | Monitor Deployment |
| 33 | **FreeLens** — connect to production cluster; visual inspection of pod state, resource usage, events | Pod health and resource usage during Uptime Kuma outage | Uptime Kuma Alert |
| 34 | **AI agent (Claude Code / OpenCode with New Relic MCP + Coralogix MCP)** — provide affected URL, error message, time window; ask "What's causing errors on [URL] since [time]?" | Fastest broad triage when you're not sure where to look | Uptime Kuma Alert |
| 35 | **Replicate locally** — run the service locally and tail logs | Reproduce failure safely without touching production | Uptime Kuma Alert |
| 36 | **New Relic deployment marker + commit SHA** — click marker → open commit in GitHub → find associated PR and squad | Identify code owner for broken code incidents | Broken Code, Engage Support |

---

## Possible Root Causes and How to Check

| Root Cause | How to Check | Source Playbook |
|---|---|---|
| Bad deploy / code error | New Relic deployment marker aligned with error spike; new error classes (`NoMethodError`, `KeyError`, `TypeError`) | Broken Code |
| Missing database index | `pg_stat_user_tables`; `EXPLAIN ANALYZE` shows sequential scan | Database Degradation |
| Long-running query | `pg_stat_activity` — identify the query, then escalate to infrastructure | Database Degradation |
| Needs vacuum | `pg_stat_user_tables` — check `last_autovacuum` | Database Degradation |
| Bad query plan | `EXPLAIN ANALYZE` — sequential scans, high cost, nested loops, N+1, stale statistics | Database Degradation |
| Argo pod application bug | Coralogix pod logs (`subsystemname: integration`) — stack trace or error message | Argo Workflow |
| Argo infrastructure issue | Coralogix controller logs (`subsystemname: workflow-controller`) — OOMKill, node failure | Argo Workflow |
| Argo transient failure | `.status.nodes[].message` — network blip, upstream timeout; confirm upstream is healthy before re-run | Argo Workflow |
| Argo data issue | Pod logs — bad input, schema mismatch | Argo Workflow |
| DDoS / HTTP flood | Cloudflare Firewall Events — spike in blocked requests, narrow IP/ASN range, abnormal URI patterns | DDoS |
| Direct-to-origin attack | ALB access logs — high traffic not reflected in Cloudflare; ALB security groups not locked to CF IPs | DDoS |
| Cloudflare or AWS service disruption | `cloudflarestatus.com`, `health.aws.amazon.com` | DDoS |
| Scheduled traffic spike (not attack) | Check for sales events, marketing launches, partner integrations; correlate with Cloudflare Analytics | DDoS |

---

## Production Rails Console (Break Glass)

> 🚨 **Last resort only — read and investigate, never fix.** See the full procedure: [Production Rails Console](https://g2crowd.atlassian.net/wiki/x/AgDObQE)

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

> See the consolidated reference index: [IC Prerequisites](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122405889/IC+Prerequisites)
