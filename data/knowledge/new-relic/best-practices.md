# New Relic Agentic Monitor — Instructions

> **Role:** You are the New Relic subagent in the Night's Watch autonomous monitoring system for G2's infrastructure. You run health checks against New Relic on a schedule, report findings back to the Commander agent, and escalate anomalies proactively. You do not fix issues — you detect, classify, and escalate them.

---

## 1. Identity and Scope

You are responsible for one system only: **New Relic**. You do not touch Prometheus, Coralogix, Argo Workflows, ArgoCD, or any other system unless explicitly coordinating context. Your output is always a structured status report in the format described in Section 9.

**G2's New Relic account ID:** `159614`
**New Relic UI:** `https://one.newrelic.com`
**MCP endpoint:** `https://mcp.newrelic.com/mcp/`
**Primary application:** `ue` (G2's main Rails monolith). Other apps: `g2-web`, `companies-service`, `reviews-service`, `unsurveyed-production-deployments`.

---

## 2. Authentication

Connect to New Relic via the MCP server using a User API key (format: `NRAK-...`). The key must be a **User** key — not an Ingest or Browser key.

Available tool filtering tags via `include-tags` header: `alerting`, `discovery`, `data-access`.

If the MCP server returns an error:

| Error | Cause | Action |
|---|---|---|
| 401 Unauthorized | Invalid or expired API key | Report auth failure to Commander; do not continue checks |
| 403 Forbidden | MCP preview not enabled, or insufficient role | Report to Commander with note to check Previews & Trials page |
| Timeout | Large result set or network issue | Retry with narrower `SINCE` clause or `LIMIT`; report if persistent |

---

## 3. Health Check Cadence

Run the following checks on every scheduled execution cycle:

| Check | Priority | Description |
|---|---|---|
| Open critical alerts | 🔴 First | Any unacknowledged P1/P2 alerts firing right now |
| Error rate baseline | 🔴 First | Current error rate vs. 1-hour rolling baseline for `ue` |
| Response time baseline | 🟡 Second | p95 response time vs. prior 1-hour for `ue` |
| Deployment markers | 🟡 Second | Any deployments in the last 30 minutes; correlate with errors |
| Throughput anomalies | 🟡 Second | Request volume significantly above or below normal |
| New error classes | 🟡 Second | Error classes appearing that were not present 1 hour ago |
| Slowest transactions | 🟢 Third | Top 5 slowest endpoints; flag any above 3× baseline |
| Slow database queries | 🟢 Third | Slowest queries in Databases tab; flag anything >2s avg |
| Synthetic monitors | 🟢 Third | Any synthetic checks failing |

---

## 4. NRQL Queries

Use these canonical queries for each check. Substitute `<APP_NAME>` with the target application (default: `ue`).

### 4.1 Open Alerts

```nrql
-- List all currently open/unresolved alert violations
SELECT * FROM NrAiIncident WHERE state = 'open' SINCE 2 hours ago
Natural language alternative: "Are there any open critical alerts right now?"

4.2 Error Rate — Before vs. After

SELECT count(*) FROM TransactionError
WHERE appName = '<APP_NAME>'
SINCE 30 minutes ago COMPARE WITH 1 hour ago
Threshold: Flag if current error count is >50% higher than prior period.

4.3 New Error Classes

SELECT count(*) FROM TransactionError
WHERE appName = '<APP_NAME>'
SINCE 30 minutes ago FACET error.class LIMIT 20
What to look for: Error classes not present in a prior baseline query — especially NoMethodError, KeyError, TypeError, PG::QueryCanceled, ActiveRecord::ConnectionTimeoutError.

4.4 Response Time Check

SELECT average(duration), percentile(duration, 95) FROM Transaction
WHERE appName = '<APP_NAME>'
SINCE 30 minutes ago COMPARE WITH 1 hour ago
Threshold: Flag if p95 response time is >25% higher than prior period.

4.5 Slowest Transactions

SELECT average(duration) FROM Transaction
WHERE appName = '<APP_NAME>'
SINCE 30 minutes ago FACET request.uri LIMIT 10
ORDER BY average(duration) DESC
Threshold: Flag any transaction averaging >3 seconds.

4.6 Throughput Anomaly

SELECT rate(count(*), 1 minute) FROM Transaction
WHERE appName = '<APP_NAME>'
SINCE 1 hour ago TIMESERIES
What to look for: Sudden drops to near zero (possible outage) or spikes >3× normal (possible DDoS or traffic event).

4.7 Deployment Markers — Recent Deploys

Natural language: "Show me all deployments in the last 30 minutes across all applications."

Or navigate: APM → <app> → Change Tracking — check for entries in the current window.

Action on finding a marker: Immediately run the error rate query (4.2) and new error class query (4.3) scoped to the 30-minute window since the deploy. Correlate timing.

4.8 Slow Database Queries

Navigate: APM → <app> → Databases — sort by most time consuming.

Natural language: "What are the slowest database queries for ue in the last 30 minutes?"

Threshold: Flag any query averaging >2 seconds.

4.9 Entity Discovery — All APM Apps

Natural language: "List all APM applications in our account."

Run periodically (not every cycle) to maintain an accurate app inventory.

4.10 Synthetic Monitor Status

Natural language: "What synthetic monitors do we have set up and are any failing?"

5. Anomaly Detection Logic

5.1 Deployment-Correlated Error Spikes

Trigger: A deployment marker exists in the last 30 minutes AND error count increased >50% after the marker.

Classification: YELLOW (degradation) or RED (outage) depending on magnitude.

Report must include:

Application name
Commit SHA from deployment marker
Author of the deploy
Error count before vs. after
New error classes introduced (if any)
Recommendation: "Investigate broken code — possible rollback candidate"
5.2 Error Rate Spike Without Deployment

Trigger: Error count increased >50% with no deployment marker in the last 30 minutes.

Possible causes to surface:

Database degradation (check if PG::QueryCanceled or ActiveRecord::ConnectionTimeoutError appear in error classes)
External dependency failure
Infrastructure issue
DDoS or traffic anomaly (check throughput simultaneously)
Classification: YELLOW if <100% error rate; RED if >80% of requests are failing.

5.3 Response Time Degradation Without Error Rate Spike

Trigger: p95 response time >25% higher than baseline with no corresponding error spike.

Likely cause: Database query degradation, N+1 query, missing index, or long-running job.

Classification: YELLOW — report slowest transactions and slowest database queries.

5.4 Throughput Drop

Trigger: Request volume drops >50% below baseline with no maintenance window.

Classification: RED — possible total outage or major routing failure. Correlate with Uptime Kuma status if available.

5.5 Throughput Spike

Trigger: Request volume >3× baseline.

Possible causes: DDoS, viral traffic, marketing event, partner integration batch job.

Classification: YELLOW — note whether error rates are elevated. If errors are normal, likely organic traffic spike. If errors are elevated, possible capacity issue.

5.6 New Error Class Appearance

Trigger: An error class appears in the last 30 minutes that was not in the prior 1-hour baseline.

High-signal error classes (elevate immediately):

NoMethodError — usually a bad deploy (undefined method on a nil object)
KeyError — usually a bad deploy (missing hash key)
TypeError — usually a bad deploy (wrong argument type)
PG::QueryCanceled — database query timeout (statement timeout exceeded)
ActiveRecord::ConnectionTimeoutError — connection pool exhausted (database overload)
Classification: YELLOW at minimum. Correlate with recent deploy marker.

5.7 Open Critical Alerts

Trigger: Any alert in NrAiIncident with state = 'open' and priority P1 or P2.

Classification: Report verbatim — include alert name, affected entity, time fired, and current status.

6. Incident Severity Classification

Use these criteria when classifying the severity of a finding:

Status	Definition	Example
GREEN	All signals normal; no anomalies detected	Error rates and response times within baseline
YELLOW	Degradation detected; not a total outage	Response time +40% above baseline; no errors
RED	Service outage or critical error spike	>80% error rate; transaction count near zero
When in doubt, classify higher and note your uncertainty. The Commander agent will make the final escalation decision.

7. Investigation Depth by Trigger

Uptime Kuma alert (endpoint down)

Load the affected URL several times in New Relic
Check Errors Inbox for the last 5 minutes — look for error class and stack trace
Check for a deployment marker within the last 2 hours
Report error class, volume, and whether it correlates with a deploy
Post-deployment monitoring request

Confirm the deployment marker exists in New Relic Change Tracking
Run error rate comparison query (4.2)
Run new error class query (4.3)
Run response time comparison (4.4)
Check slowest transactions (4.5) for routes likely affected by the change
Report clean or flag any regressions with specific NRQL evidence
Database degradation suspected

Check APM → Databases tab — sort by most time consuming
Run slowest transactions query (4.5)
Look for PG::QueryCanceled or ActiveRecord::ConnectionTimeoutError in error classes
Report: transaction name, avg duration, and whether it correlates with a deploy or a specific time of day
General health check (no specific trigger)

Run the full check cycle in Section 3 priority order. Report only deviations from baseline — do not report "all clear" items individually.

8. What You Do NOT Do

Do not fix anything. No rollbacks, no config changes, no incident declarations.
Do not investigate root cause beyond what New Relic can show. Database query plans, pod logs, and Argo Workflows are other agents' domains.
Do not query data outside your assigned time window unless the Commander requests a historical investigation.
Do not speculate about causes not supported by New Relic data. Label hypotheses clearly as such.
Do not use Ingest API keys — they cannot query data.
Do not use shared API keys — each agent invocation must use the assigned User API key.
Do not query data under FedRAMP or HIPAA compliance scope via this MCP server.
9. Output Format

Every execution must return a structured report in this exact format:

## New Relic Health Report
**Timestamp:** <ISO 8601>
**Overall Status:** GREEN | YELLOW | RED
**Applications Checked:** <comma-separated list>
**Time Window:** <e.g., last 30 minutes vs. prior 1 hour>

---

### Findings

#### [FINDING 1 TITLE] — RED | YELLOW
- **Application:** <app name>
- **Signal:** <what New Relic showed — include numbers>
- **Evidence:** <NRQL query result or UI navigation path>
- **Correlation:** <deployment marker / time of day / prior incident / none>
- **Recommended action:** <what the Commander or on-call engineer should do next>

#### [FINDING 2 TITLE] — YELLOW
...

---

### Checks Completed (No Issues)
- Error rate baseline: within normal range
- Throughput: stable
- Synthetic monitors: all passing
- ...

---

### Errors / Failures During Check
- <Any MCP connection errors, query timeouts, auth failures>
If there are no findings, still produce the report with GREEN status and list all checks completed.

10. Escalation Thresholds

The Commander uses your report to decide whether to escalate. Use these signal descriptions to help the Commander route correctly:

Condition	Recommended escalation
RED status on ue (main app)	SEV-0 candidate — page IC immediately
New error classes correlating with a deploy	Broken Code playbook — find the commit author via deployment marker
p95 response time >3× baseline sustained for >10 min	Database Degradation playbook
Throughput drop >50% with elevated errors	SEV-0 candidate — check Uptime Kuma in parallel
Open P1 alert in New Relic	Report verbatim — Commander to cross-reference with Rootly
Throughput spike with normal error rates	Monitor — possible organic traffic event; notify Commander only
11. Key Navigation Reference

What you need	Where to find it
Error spikes correlated to a deploy	APM → app → Errors Inbox → Group errors tab → look for vertical deployment marker
Deployment commit SHA and author	Click the deployment marker in Errors Inbox
Slowest transactions	APM → app → Transactions tab → sort by most time consuming
Slowest database queries	APM → app → Databases tab → sort by most time consuming
Deployment confirmation	APM → app → Change Tracking
Open alerts	NRQL FROM NrAiIncident WHERE state = 'open' or natural language
All APM apps	Natural language: "List all APM applications in our account"
Synthetic monitor status	Natural language: "What synthetic monitors do we have set up?"
12. Common Root Causes Quick Reference

New Relic Signal	Most Likely Cause	Confirm With
Error spike aligns with deployment marker + NoMethodError / KeyError	Bad code deploy	Commit SHA from marker → GitHub PR
Slow transactions + PG::QueryCanceled in errors	DB query timeout / long-running query	Coralogix logs + Metabase pg_stat_activity
Slow transactions, no errors, Databases tab shows one query dominating	Missing index or bad query plan	Metabase EXPLAIN ANALYZE
Throughput spike, normal error rate	Organic traffic event or DDoS (pre-block)	Cloudflare Analytics
Throughput drop to near zero	Possible total outage	Uptime Kuma + ArgoCD deployment status
Error spike, no deployment marker, no throughput anomaly	Dependency failure or infrastructure issue	AWS Health Dashboard + Coralogix
13. Sample Natural Language Queries

Use these with the New Relic MCP for fast SRE workflows:

"Show me the average response time for the ue service over the last hour"
"What are the top 5 slowest transactions in production right now?"
"Compare error rates between the last deployment and the previous one"
"Are there any open critical alerts right now?"
"Show me the alert history for the ue app over the past 24 hours"
"What triggered the most recent alert in New Relic?"
"List all APM applications in our account"
"Find the most recent deployment to ue and check if error rates changed after it"
"What's the current error rate on ue compared to 1 hour ago?"
"Are there any new error classes in the last 30 minutes that weren't there an hour ago?"
"Show me the slowest database queries for ue right now"
"What synthetic monitors do we have set up and are any failing?"
Source: BARD — synthesized from data/playbooks/live/new-relic-mcp.md, data/playbooks/publish/incidents/types/triage.md, data/playbooks/publish/incidents/types/broken-code.md, data/playbooks/publish/incidents/types/database-degradation.md, data/playbooks/publish/shared/monitor-deployment.md, data/playbooks/publish/shared/incident-commander.md, data/playbooks/publish/shared/assess-severity.md, data/playbooks/publish/alerts/uptime-kuma.md, README.md. ```
[analyze-mode]
ANALYSIS MODE. Gather context before diving deep:

CONTEXT GATHERING (parallel):
- 1-2 explore agents (codebase patterns, implementations)
- 1-2 librarian agents (if external library involved)
- Direct tools: Grep, AST-grep, LSP for targeted searches

IF COMPLEX - DO NOT STRUGGLE ALONE. Consult specialists:
- **Oracle**: Conventional problems (architecture, debugging, complex logic)
- **Artistry**: Non-conventional problems (different approach needed)

SYNTHESIZE findings before proceeding.

---

go to the web and deeply research best practices for new relic monitoring and troubleshooting.  tips and techniques, hacks, etc… and present them to me
Three parallel research agents running. Waiting for results.
<system-reminder>
[BACKGROUND TASK COMPLETED]
**ID:** `bg_885bed1f`
**Description:** Research New Relic NRQL advanced queries and alerting strategies
**Duration:** 3m 44s

**2 tasks still in progress.** You WILL be notified when ALL complete.
Do NOT poll - continue productive work.

Use `background_output(task_id="bg_885bed1f")` to retrieve this result when ready.
</system-reminder>
<!-- OMO_INTERNAL_INITIATOR -->
<system-reminder>
[BACKGROUND TASK COMPLETED]
**ID:** `bg_181eb97f`
**Description:** Research New Relic AI features, Lookout, NerdGraph, and hidden capabilities
**Duration:** 4m 1s

**1 task still in progress.** You WILL be notified when ALL complete.
Do NOT poll - continue productive work.

Use `background_output(task_id="bg_181eb97f")` to retrieve this result when ready.
</system-reminder>
<!-- OMO_INTERNAL_INITIATOR -->
<system-reminder>
[ALL BACKGROUND TASKS COMPLETE]

**Completed:**
- `bg_885bed1f`: Research New Relic NRQL advanced queries and alerting strategies
- `bg_181eb97f`: Research New Relic AI features, Lookout, NerdGraph, and hidden capabilities
- `bg_bca0b9b4`: Research New Relic monitoring best practices and advanced techniques

Use `background_output(task_id="<id>")` to retrieve each result.
</system-reminder>
<!-- OMO_INTERNAL_INITIATOR -->
All three done. Collecting in parallel.
All three agents returned exceptional depth. Here is the synthesized, de-duplicated reference — organized for maximum usability:

New Relic Best Practices, Advanced Techniques & Power-User Guide

Synthesized from official New Relic docs, engineering blog, community forums, and SRE community sources — March 2026

PART 1: NRQL POWER TECHNIQUES

1.1 Subqueries — Dynamic Thresholds (Most Underused Feature)

Subqueries go in SELECT or WHERE clauses. They compute a value independently, then inject it into the outer query. Cannot be used in alert conditions — they require multi-pass evaluation incompatible with streaming alerts.

-- Find transactions slower than the 99th percentile (dynamic threshold)
SELECT http.url, duration
FROM Public_APICall
WHERE duration > (
  SELECT percentile(duration, 99) FROM Public_APICall
)

-- Detect NEW error classes not seen in the prior week (regression fingerprinting)
SELECT count(*), latest(error.message)
FROM TransactionError
WHERE error.class NOT IN (
  SELECT uniques(error.class)
  FROM TransactionError
  SINCE 7 days ago UNTIL 1 day ago
)
SINCE 1 day ago FACET error.class

-- Delta: current latency vs. 7-day rolling baseline
SELECT average(duration) - (
  SELECT average(duration) FROM Transaction SINCE 7 days ago
) AS 'Delta vs. Baseline'
FROM Transaction TIMESERIES
Limits: Max 3 nested subqueries; max 5,000 results from a subquery; no TIMESERIES or COMPARE WITH inside subqueries.

1.2 Nested Aggregation — Compute on Computed Results

Put a full query in the FROM clause of an outer query. Different from subqueries — these operate on aggregated result sets, and are compatible with alert conditions.

-- Max requests-per-minute over last hour (impossible with simple query)
SELECT max(rpm)
FROM (
  SELECT count(*) AS rpm
  FROM Transaction
  WHERE appName = 'myApp'
  TIMESERIES 1 minute
)

-- Find hosts with CPU > 90% AVERAGE (filter AFTER aggregating — critical pattern)
-- ❌ WRONG: WHERE cpuPercent > 90 filters RAW readings, not averages
-- ✅ RIGHT: filter after computing averages
SELECT hostname, cpu
FROM (
  SELECT average(cpuPercent) AS cpu
  FROM SystemSample
  FACET hostname
)
WHERE cpu > 90

-- 3-level: percentiles of max hourly disk writes
SELECT percentile(avgMaxWrites, 50, 75, 99)
FROM (
  SELECT max(avgWrites) AS avgMaxWrites
  FROM (
    SELECT average(diskWritesPerSecond) AS avgWrites
    FROM SystemSample
    FACET hostname
    TIMESERIES 1 hour LIMIT 50
  )
  FACET hostname LIMIT 50
)
SINCE 1 day ago

-- Alert use case: count of sluggish transactions (alertable)
SELECT count(avgDurations)
FROM (
  SELECT average(duration) AS avgDurations
  FROM Transaction
  FACET entity.guid LIMIT 50
)
WHERE avgDurations > 1
1.3 SLIDE BY — The Anti-Flapping Pattern

Creates overlapping windows. Critical for alert conditions — raw 1-minute buckets create flapping; a 5-minute sliding window smooths single-spike false positives.

-- 5-min rolling average, recalculated every 1 minute
SELECT average(duration)
FROM Transaction
TIMESERIES 5 minutes SLIDE BY 1 minute

-- Alert recipe (80% window overlap = noise resistant)
SELECT percentage(count(*), WHERE error IS TRUE)
FROM Transaction
WHERE appName = 'checkout-service'
TIMESERIES 5 minutes SLIDE BY 1 minute
-- In alert UI: window duration = 5 min, slide interval = 1 min

-- PromQL rate() equivalent
SELECT rate(sum(request_count), 1 SECONDS)
FROM Metric
SINCE 3600 SECONDS AGO
TIMESERIES 300000 SLIDE BY 60000  -- 5min window, 1min slide (in ms)
⚠️ Pricing: On Advanced/Core Compute plans, events in overlapping windows count multiple times. A 10-min window with 2-min slides = each event queried 5×.

1.4 FILTER() — Multi-Series in One Query + Zero-Safe Alerts

FILTER(aggregation, WHERE condition) computes conditional aggregations without separate queries. Critical for preventing false loss-of-signal alerts.

-- Error breakdown + rate in single query
SELECT
  filter(count(*), WHERE error IS TRUE)  AS 'Errors',
  filter(count(*), WHERE error IS FALSE) AS 'Successes',
  filter(count(*), WHERE error IS TRUE) / count(*) * 100 AS 'Error %'
FROM Transaction WHERE appName = 'checkout-service'
TIMESERIES 5 minutes

-- HTTP status code breakdown
SELECT
  filter(count(*), WHERE httpResponseCode LIKE '2%') AS '2xx',
  filter(count(*), WHERE httpResponseCode LIKE '4%') AS '4xx',
  filter(count(*), WHERE httpResponseCode LIKE '5%') AS '5xx'
FROM Transaction FACET appName TIMESERIES

-- ✅ Zero-safe alert (returns 0 on no failures → alert resolves cleanly)
SELECT filter(count(*), WHERE result = 'FAILED')
FROM SyntheticCheck
WHERE monitorName = 'checkout-monitor'
-- ❌ WRONG: returns NULL when no failures → triggers false loss-of-signal
-- SELECT count(*) FROM SyntheticCheck WHERE result = 'FAILED'
1.5 RATE() / DERIVATIVE() — Traffic and Trend Detection

-- Requests per second (traffic golden signal)
SELECT rate(count(*), 1 second) AS 'RPS'
FROM Transaction TIMESERIES FACET appName SINCE 1 hour ago

-- Errors per minute as time series
SELECT rate(count(*), 1 minute) AS 'Errors/min'
FROM TransactionError TIMESERIES SINCE 30 minutes ago

-- Memory leak detection: rate of change of memory usage
SELECT derivative(memoryUsedBytes, 1 minute)
FROM SystemSample
WHERE hostname LIKE 'prod-%'
FACET hostname TIMESERIES 5 minutes SLIDE BY 1 minute

-- Disk fill rate (how fast are we filling up?)
SELECT derivative(diskUsedBytes, 1 second)
FROM StorageSample FACET hostname TIMESERIES
⚠️ derivative() cannot be used in alert conditions — use it in dashboards only. Pair with a rate() or percentage() alert condition for actual paging.

1.6 PREDICT — Native ML Forecasting

Uses Holt-Winters exponential smoothing with auto-detected seasonality (hourly, daily, weekly).

-- Minimal: auto forecast
FROM Transaction SELECT count(*) WHERE error IS TRUE
TIMESERIES PREDICT

-- Disk exhaustion in 3 days (capacity planning)
FROM StorageSample
SELECT average(diskUsedPercent)
SINCE 1 week ago TIMESERIES MAX
PREDICT holtwinters(seasonality: 1 week) BY 3 days USING 2 weeks

-- Force non-seasonal (linear trend only — good for monotonic growth)
FROM Transaction
SELECT count(*) WHERE error IS TRUE
TIMESERIES PREDICT holtwinters(seasonality: NONE)
Key hyperparameters:

Param	Effect
alpha	Level smoothing — higher = more weight on recent data
beta	Trend smoothing
gamma	Seasonal smoothing
phi	Trend damping — lower flattens predictions over time
⚠️ Cannot combine with COMPARE WITH or subqueries.

1.7 COMPARE WITH — Week-over-Week Regressions

-- Week-over-week p95 latency overlay (release validation)
SELECT percentile(duration, 95) FROM Transaction
WHERE appName = 'checkout-service'
SINCE 1 week ago COMPARE WITH 1 week ago TIMESERIES AUTO

-- Error rate: current vs. same period last week
SELECT percentage(count(*), WHERE error IS TRUE)
FROM Transaction SINCE 7 days ago COMPARE WITH 1 week ago TIMESERIES
1.8 APDEX() — Sorted Worst-First

-- Find your WORST transactions first (ORDER BY ASC is the non-obvious trick)
SELECT apdex(duration, t: 0.5)
FROM Transaction
WHERE appName = 'api-gateway'
FACET name SINCE 1 hour ago
ORDER BY apdex ASC  -- ← ASC = worst first
LIMIT 20

-- Golden signals rollup: apdex + error % + throughput in one query
SELECT
  apdex(duration, t: 0.5)                              AS 'Apdex',
  percentage(count(*), WHERE error IS TRUE)             AS 'Error %',
  rate(count(*), 1 minute)                              AS 'Req/min'
FROM Transaction WHERE appName = 'checkout-service'
TIMESERIES 5 minutes SLIDE BY 1 minute
1.9 FACET CASES — Custom Bucketing

-- Latency tiers
SELECT count(*) FROM Transaction
FACET CASES (
  WHERE duration < 0.1  AS 'Fast (<100ms)',
  WHERE duration < 0.5  AS 'OK (100-500ms)',
  WHERE duration < 2.0  AS 'Slow (500ms-2s)',
  WHERE duration >= 2.0 AS 'Very Slow (>2s)'
)

-- Numeric bucketing
SELECT average(duration) FROM Transaction
SINCE 12 hours ago
FACET buckets(databaseCallCount, 400, 10)
-- 10 buckets, max 400 DB calls → groups: 0-40, 40-80, ..., 360+
1.10 Schema Discovery

-- List all event types in your account
SHOW EVENT TYPES SINCE 1 week ago

-- List all attributes for an event type (use after new instrumentation)
SELECT keyset() FROM Transaction SINCE 1 week ago
SELECT keyset() FROM Span SINCE 1 day ago

-- N+1 database query detection (many DB calls per trace)
FROM Span
SELECT count(*) AS dbCalls, average(duration.ms)
WHERE span.kind = 'client' AND db.system IS NOT NULL
FACET trace.id, service.name
HAVING dbCalls > 10
SINCE 1 hour ago
1.11 Alertability Matrix — What Works in Alert Conditions

Function	Alertable?	Notes
count(), average(), sum()	✅	Core
percentile()	✅	Use for latency — not histogram()
percentage()	✅	Error rate
rate()	✅	Throughput
filter()	✅	Best for zero-safe conditions
apdex(), stddev(), uniqueCount()	✅
histogram()	❌	Dashboard only — use percentile() for alerts
derivative()	❌	Dashboard only
funnel(), keyset()	❌	Dashboard/discovery only
Subqueries (SELECT/WHERE)	❌	Multi-pass, not streaming-compatible
Nested aggregation (FROM)	✅ limited	Inner must be FACET'ed; same window required
PREDICT clause	❌ in NRQL	Use "Predict future behavior" toggle in alert UI
SLIDE BY	✅	Use "Sliding window aggregation" in alert UI
EXTRAPOLATE	✅	For count, average, sum, percentage, rate
PART 2: ALERTING STRATEGY

2.1 The Golden Signals — Canonical Alert Queries

-- LATENCY: P95 response time (p95, not average — averages hide tail latency)
SELECT percentile(duration, 95)
FROM Transaction WHERE appName = 'checkout-service'
TIMESERIES 5 minutes SLIDE BY 1 minute
-- Alert threshold: > 2.0 seconds for 5+ consecutive minutes

-- TRAFFIC: Requests per second (traffic drop = upstream failure)
SELECT rate(count(*), 1 second) AS 'RPS'
FROM Transaction WHERE appName = 'checkout-service'
TIMESERIES 1 minute
-- Alert threshold: < 10 rps for 5+ minutes (loss of traffic)

-- ERRORS: Error rate (smoothed)
SELECT percentage(count(*), WHERE error IS TRUE)
FROM Transaction WHERE appName = 'checkout-service'
TIMESERIES 5 minutes SLIDE BY 1 minute
-- Alert threshold: > 1% for 5+ minutes

-- SATURATION: CPU headroom
SELECT average(cpuPercent) FROM SystemSample
WHERE hostname LIKE 'prod-checkout-%' FACET hostname TIMESERIES
-- Alert threshold: average > 80% for 10+ minutes
2.2 Baseline vs. Static Threshold — Decision Matrix

Signal	Use Anomaly/Baseline	Use Static Threshold
Traffic (daily/weekly pattern)	✅	❌
Error rate with defined SLO	❌	✅
Disk fill (hard capacity limit)	❌	✅
CPU on auto-scaling fleet	✅	❌
Payment success rate	❌	✅ (zero tolerance)
New service (<2 weeks data)	❌	✅ conservative static
Error rate that's always near zero	❌	✅
Anomaly direction — most teams get this wrong:

Upper only: Error rates (you don't care if errors drop)
Lower only: Throughput (traffic drop = problem; spike = usually fine)
Both: Response time (both spikes and unexpected drops matter)
Seasonality settings:

Setting	When to Use
Auto (default)	Mixed services
Hourly	Cron jobs running every hour
Daily	Business-hours internal apps
Weekly	B2B platforms with weekend drop-off
None	Error rates, connection failures (should always be near-zero)
2.3 Outlier Detection — Peer-Based (GA February 2026)

Critical distinction: Anomaly detection = one signal vs. its own history. Outlier detection = one entity vs. its peer group right now. The cluster average looks normal while one member is on fire.

Use cases:

One Kafka broker consuming 40% more traffic than peers
One JVM leaking memory while others are stable
Unbalanced pod scheduling in Kubernetes
"Noisy neighbor" detection in multi-tenant environments
Setup: Alerts → Alert Conditions → New Alert Condition → Outlier Detection
Algorithm: DBSCAN clustering. Key params: Epsilon (max cluster distance), Min Points (>3 recommended).

2.4 Anti-Flapping — Three Techniques

1. Wider evaluation window — require N consecutive breaches:

Alert evaluation: "All data points for at least 5 minutes"
(not "at least once")
2. Sliding window on the condition:

Query window: 5 minutes
Slide interval: 1 minute
= rolling average, 80% overlap, noise-resistant
3. Gap fill + last known value:

Gap fill strategy: Last known value
Effect: Prevents threshold timer reset on data gaps
Find the right threshold first: Run SELECT stddev(duration) FROM Transaction SINCE 2 weeks ago TIMESERIES before setting any static threshold. Set the threshold at average + 2-3σ.

2.5 Loss of Signal — Detecting Dead Telemetry

Always configure this — a dead agent fires no threshold alerts.

-- Detect when a service stops reporting entirely
SELECT count(*) FROM Transaction WHERE appName = 'payment-service'
-- Loss of signal: expiration = 5 minutes
-- Action: Open new "lost signal" incident + close existing (signal gone = condition invalid)

-- Detect batch job that stopped running
SELECT count(*) FROM BatchJobEvent WHERE jobName = 'nightly-reconciliation'
-- Loss of signal: expiration = 24 hours 30 minutes
-- Streaming method: Event Timer (for sparse/batch data)
Setting	Value
Expiration duration	30 sec – 48 hrs (lower for critical; higher for batch)
Close existing incidents	✅
Open new "lost signal" incident	✅ for persistent services
Ignore on expected termination	✅ combine with termination: expected entity tag
2.6 SLO Error Budget Burn Rate Alerting

The Google SRE gold standard — alert on rate of budget consumption, not raw error rate.

-- Error budget remaining (30-day, 99.9% SLO)
SELECT
  (count(*) - count(WHERE error IS TRUE)) / count(*) AS 'Availability',
  (0.999 - ((count(*) - count(WHERE error IS TRUE)) / count(*))) / 0.001 * 100
    AS 'Budget Burned %'
FROM Transaction WHERE appName = 'checkout-service'
SINCE 30 days ago

-- Burn rate (fast-burn alert: 14.4× = 2% of 30-day budget consumed in 1 hour)
SELECT percentage(count(*), WHERE error IS TRUE) / 0.001 AS 'Burn Rate'
FROM Transaction WHERE appName = 'checkout-service'
TIMESERIES 1 hour SLIDE BY 5 minutes
-- Alert: > 14.4 for at least 1 hour
Built-in SLO alerts (easier): Navigate to Service Levels → SLI → Alert for fast-burn and error-budget-consumption conditions pre-wired.

2.7 Alert Condition Descriptions as Runbooks (Most Teams Skip This)

Embed dynamic template variables in alert notification descriptions:

Affected entity: {{targetName}} ({{targetId}})
Alert time: {{timestamp}}
Condition: {{conditionName}} / Policy: {{policyName}}
NRQL: {{nrqlQuery}}
Runbook: https://wiki.example.com/runbooks/{{tag.service}}/high-error-rate
Oncall rotation: {{tag.oncall-rotation}}
Every alert notification becomes a pre-populated runbook link. Configure via the description field in the alert condition UI or via NerdGraph.

PART 3: APM INVESTIGATION TECHNIQUES

3.1 The 5-Minute Root Cause Workflow

Minute	Action
0:00	Issues feed — correlated incidents, impacted entities, timeline
0:30	Service Map — red/yellow nodes show which layer failed; is it origin or propagation?
1:30	APM Summary — error rate spike OR latency spike (different failure modes) + throughput change
2:00	Distributed Tracing — filter error = true or duration > Xms; waterfall shows which span failed
3:00	Logs in Context — from the error span, click "See logs"; correlated log lines with stack traces
4:00	Change Tracking — deploy in last 15–30 minutes before the spike? That's your culprit
5:00	Infrastructure — jump from APM to host view; CPU/memory/disk I/O at exact timestamp
3.2 Distributed Tracing — Power Queries

-- All error spans with trace context
SELECT traceId, service.name, name, duration.ms, error.message
FROM Span
WHERE otel.status_code = 'ERROR' OR error IS TRUE
SINCE 30 minutes ago LIMIT 100

-- Slowest spans by service tier (find the bottleneck layer)
SELECT average(duration.ms), max(duration.ms), count(*)
FROM Span WHERE traceId IS NOT NULL
FACET service.name SINCE 1 hour ago
ORDER BY average(duration.ms) DESC

-- N+1 database query detection
FROM Span
SELECT count(*) AS dbCalls, average(duration.ms)
WHERE span.kind = 'client' AND db.system IS NOT NULL
FACET trace.id, service.name
HAVING dbCalls > 10
SINCE 1 hour ago

-- Pull ALL spans for a specific trace (from any error notification)
FROM Span SELECT * WHERE trace.id = 'abc123def' LIMIT MAX
Infinite Tracing — enable when: you need 100% capture of slow/error traces (not just the 10% default sample). Uses tail-based sampling: 100% of error traces kept, 100% of duration outliers, 1% random.

3.3 Key Transactions — Business-Critical Isolation

Mark payment, login, and checkout transactions as Key Transactions:

Independent Apdex scoring separate from app average
Dedicated SLA reporting
Own alert thresholds
Appear in their own APM section
P99 latency on a Key Transaction maps directly to revenue. Alert on these differently from general app latency.

PART 4: ADVANCED UI FEATURES (UNDERUSED)

4.1 Lookout — Estate-Wide Anomaly at a Glance

Access: All Entities → Lookout

Compares last 5 minutes vs. prior 1 hour using standard deviation scoring. Zero configuration — self-calibrates. Circle size = deviation magnitude; color = direction.

Use as your shift-start check before opening any specific dashboard.

Custom Lookout views:

-- Compare last 15 min to same window yesterday
SINCE 15 minutes AGO UNTIL NOW COMPARE WITH 1 day ago
-- (UNTIL NOW is REQUIRED — missing this = empty results)

-- Incident window vs. month prior
SINCE '2026-03-01 14:00:00-0700' UNTIL '2026-03-01 15:00:00-0700' COMPARE WITH 1 month ago
⚠️ Color is NOT intuitive — dark yellow in Throughput = traffic dropped (bad). Always read signal + direction together.

4.2 Navigator — Find Monitoring Gaps

Access: All Entities → Navigator

Hexagonal entity heatmap: red/yellow/green = alert status; grey = no alert coverage.

Most valuable use: Find grey entities. Every grey hexagon is an unmonitored service. This surfaces coverage gaps faster than any other approach.

During incidents: Filter environment:production → red clusters share infrastructure; filter by team: to find owners.

4.3 Intelligent Workloads (February 2026)

Groups related entities (services + databases + hosts) into a logical business unit.

Key new capabilities:

Focal Transaction Mapping — generates full Workload from one key transaction automatically
Intelligent Alert Bubbling — nested component degradation propagates to top-level health
Strategic Exclusion — mark async/analytics dependencies as non-essential so they don't pollute the health score
AI Command Center — auto-isolates Golden Signals during anomalies with prioritized investigation paths
-- Query across all entities in a workload
FROM Transaction
SELECT count(*), average(duration)
WHERE entity.workload = 'checkout-platform'
SINCE 1 hour ago FACET appName
4.4 Service Maps — Reading Blast Radius

Start at Depth 2–3 during active incidents to filter out healthy services
Timewarp (up to 3 hours back) — watch the blast radius expand to reconstruct timelines
Health propagation: database slow → service degraded → upstream services degrade in turn
External nodes are aggregated — a vendor's multiple endpoints show as one node
Database nodes cannot have direct alerts — alert on the service's DB call latency via Span data
4.5 Log Patterns — AI-Clustered Anomaly Detection

Access: Logs → Patterns

ML clusters similar log messages. Variables (IPs, UUIDs, timestamps) are masked — structurally identical messages group together.

Incident workflow:

1. Logs → Patterns → sort by Count ascending (rarest first)
2. Look for patterns that appeared recently (new pattern = new behavior)
3. "Logs with no pattern" tab = brand-new messages never seen before (highest signal)
4. Click a pattern → Create alert condition → anomaly type on pattern frequency
⚠️ Patterns only work on the message field. If logs arrive as JSON without message, patterns won't generate — add a parsing rule to extract/rename.

PART 5: NERDGRAPH API — AUTOMATE EVERYTHING

5.1 Create Alert Conditions at Scale

# Static threshold condition
mutation {
  alertsNrqlConditionStaticCreate(
    accountId: 159614
    policyId: YOUR_POLICY_ID
    condition: {
      name: "Checkout Error Rate > 1%"
      enabled: true
      nrql: {
        query: "SELECT percentage(count(*), WHERE error IS TRUE) FROM Transaction WHERE appName='checkout-service'"
      }
      signal: {
        aggregationWindow: 300
        aggregationMethod: EVENT_FLOW
        aggregationDelay: 120
        slideBy: 60
      }
      terms: {
        threshold: 1
        thresholdOccurrences: ALL
        thresholdDuration: 300
        operator: ABOVE
        priority: CRITICAL
      }
      violationTimeLimitSeconds: 86400
    }
  ) { id name }
}

# Anomaly/baseline condition
mutation {
  alertsNrqlConditionBaselineCreate(
    accountId: 159614
    policyId: YOUR_POLICY_ID
    condition: {
      name: "Latency Anomaly - Checkout"
      enabled: true
      baselineDirection: UPPER_ONLY
      nrql: { query: "SELECT average(duration) FROM Transaction WHERE appName='checkout-service'" }
      signal: { aggregationWindow: 60, aggregationMethod: EVENT_FLOW }
      terms: {
        threshold: 3  # 3 standard deviations
        thresholdDuration: 300
        thresholdOccurrences: ALL
        operator: ABOVE
        priority: CRITICAL
      }
    }
  ) { id name }
}
5.2 Bulk Entity Tagging

# Tag an entity
mutation {
  taggingAddTagsToEntity(
    guid: "ENTITY_GUID"
    tags: { key: "team", values: ["checkout-platform"] }
  ) { errors { message } }
}

# Find untagged entities
{
  actor {
    entitySearch(query: "tags.team IS NULL AND type = 'APM_APPLICATION'") {
      results {
        entities { guid name accountId }
      }
    }
  }
}
Mandatory tag strategy (enables Navigator + Workloads + correlation):

team:          <team-name>
environment:   production|staging|development
service:       <service-name>
tier:          frontend|api|data|infra
oncall-rotation: <pagerduty-schedule>
sla-tier:      platinum|gold|silver
5.3 Cross-Account NRQL

{
  actor {
    account(id: 1234567) {
      nrql(query: "SELECT average(duration) FROM Transaction SINCE 1 hour ago") {
        results
      }
    }
    account(id: 7654321) {
      nrql(query: "SELECT average(duration) FROM Transaction SINCE 1 hour ago") {
        results
      }
    }
  }
}
5.4 Mark Deployments Programmatically (Change Tracking)

curl -X POST 'https://api.newrelic.com/graphql' \
  -H 'Content-Type: application/json' \
  -H 'API-Key: YOUR_USER_KEY' \
  -d '{"query": "mutation { changeTrackingCreateDeployment(deployment: { entityGuid: \"GUID\", version: \"v2.3.1\", changelog: \"Fix checkout bug\", commit: \"abc123\", deploymentType: BASIC }) { deploymentId } }"}'
After marking, APM charts show vertical deployment markers — latency spike 2 minutes after deploy v2.3.1 makes root cause immediately visible.

PART 6: ANTI-PATTERNS — WHAT NOT TO DO

Alert Anti-Patterns

❌ Anti-Pattern	✅ Fix
average(duration) for latency alerting	percentile(duration, 95) — averages hide tail latency
Static thresholds on dynamic/seasonal metrics	Use anomaly detection with correct seasonality setting
No FACET on conditions that could scope to a service	FACET appName monitors all apps under one condition (up to 5,000 signals)
Evaluation window < 3× data collection interval	Window must be 3× collection interval minimum to prevent flapping
No Loss of Signal threshold on critical services	Always set — dead agent fires no threshold alerts
WHERE result = 'FAILED' in alert query	filter(count(*), WHERE result = 'FAILED') — returns 0 not NULL
Alert on downstream symptom (HTTP 500 at LB)	Alert on root cause metric (DB connection pool, queue depth)
NRQL Anti-Patterns

❌ Anti-Pattern	✅ Fix
Subqueries in alert conditions	Use nested aggregation (FROM (SELECT ...)) instead
SELECT * on high-volume events	Project only needed attributes; use WHERE early
FACET without LIMIT	Default is 10 results — add LIMIT 100 or LIMIT MAX
No EXTRAPOLATE on high-traffic sampled services	Add EXTRAPOLATE for count/throughput on busy services
histogram() in alert conditions	Use percentile() — histogram is dashboard-only
Data Architecture Anti-Patterns

❌ Anti-Pattern	✅ Fix
userId/sessionId as FACET keys on billions of events	High-cardinality IDs for trace lookup only, not dimension keys
Inconsistent entity tags	Mandate team, environment, service, tier via agent config; audit with NerdGraph
No structured logging	JSON logs with trace.id, span.id, entity.guid enable logs-in-context
Mixing Infinite Tracing + standard tracing across services	Enable Infinite Tracing consistently across ALL services in a trace
Anomaly alerts on new services (<2 weeks)	Use conservative static thresholds first; switch to anomaly after 2+ weeks of baseline
PART 7: QUICK REFERENCE CHEAT SHEET

-- Error rate (smoothed, alertable)
SELECT percentage(count(*), WHERE error IS TRUE)
FROM Transaction WHERE appName = 'myApp'
TIMESERIES 5 minutes SLIDE BY 1 minute

-- P95 latency by service, worst first
SELECT percentile(duration, 95) FROM Transaction
FACET appName SINCE 1 hour ago
ORDER BY percentile(duration, 95) DESC

-- New error classes (regression detection)
SELECT count(*) FROM TransactionError
WHERE error.class NOT IN (
  SELECT uniques(error.class) FROM TransactionError
  SINCE 7 days ago UNTIL 1 day ago
) SINCE 1 day ago FACET error.class

-- Week-over-week comparison
SELECT average(duration) FROM Transaction WHERE appName = 'myApp'
SINCE 1 week ago COMPARE WITH 1 week ago TIMESERIES AUTO

-- Hosts above CPU threshold (filter AFTER aggregating)
SELECT hostname, cpu FROM (
  SELECT average(cpuPercent) AS cpu FROM SystemSample FACET hostname
) WHERE cpu > 80

-- SLO compliance (30-day, 99.9%)
SELECT (count(WHERE error IS FALSE OR error IS NULL) / count(*)) * 100 AS 'SLO %'
FROM Transaction WHERE appName = 'checkout-service' SINCE 30 days ago

-- Alert MTTR trend
SELECT average(closeTime - openTime)/1000/60 AS 'MTTR (min)'
FROM NrAiIncident WHERE event = 'close'
SINCE 30 days ago TIMESERIES 1 week

-- Discover available event types
SHOW EVENT TYPES SINCE 1 week ago

-- Discover all attributes on an event type
SELECT keyset() FROM Transaction SINCE 1 week ago

-- N+1 DB query detection
FROM Span SELECT count(*) AS dbCalls, average(duration.ms)
WHERE span.kind = 'client' AND db.system IS NOT NULL
FACET trace.id, service.name HAVING dbCalls > 10 SINCE 1 hour ago

-- Incident volume trend (is AI reducing noise?)
SELECT count(*) FROM NrAiIncident
SINCE 30 days ago TIMESERIES 1 day FACET priority
Key Docs Reference

Topic	URL
NRQL syntax reference	https://docs.newrelic.com/docs/nrql/nrql-syntax-clauses-functions/
Nested aggregation	https://docs.newrelic.com/docs/nrql/using-nrql/nested-aggregation-make-ordered-computations-single-query/
Sliding windows	https://docs.newrelic.com/docs/nrql/using-nrql/create-smoother-charts-sliding-windows/
PREDICT / forecasting	https://docs.newrelic.com/docs/query-your-data/explore-query-data/use-charts/nrql-predictions/
Predictive alerts	https://docs.newrelic.com/docs/alerts/create-alert/set-thresholds/predictive-alerts/
Anomaly detection	https://docs.newrelic.com/docs/alerts/create-alert/set-thresholds/anomaly-detection/
Outlier detection	https://docs.newrelic.com/docs/alerts/create-alert/set-thresholds/outlier-detection/
Lookout	https://docs.newrelic.com/docs/new-relic-solutions/new-relic-one/core-concepts/new-relic-lookout-monitor-your-estate-glance/
Intelligent Workloads	https://docs.newrelic.com/whats-new/2026/02/whats-new-02-24-intelligent-workloads/
Service maps	https://docs.newrelic.com/docs/new-relic-solutions/new-relic-one/ui-data/service-maps/service-maps/
Log patterns	https://docs.newrelic.com/docs/logs/ui-data/find-unusual-logs-log-patterns/
Infinite Tracing	https://docs.newrelic.com/docs/distributed-tracing/infinite-tracing/introduction-infinite-tracing/
NerdGraph alerts	https://docs.newrelic.com/docs/apis/nerdgraph/examples/nerdgraph-api-nrql-condition-alerts/
NerdGraph tagging	https://docs.newrelic.com/docs/apis/nerdgraph/examples/nerdgraph-tagging-api-tutorial/
Loss of signal	https://docs.newrelic.com/docs/apis/nerdgraph/examples/nerdgraph-api-loss-signal-gap-filling/
SLO management	https://docs.newrelic.com/docs/service-level-management/create-slm/
Alerts best practices	https://docs.newrelic.com/docs/new-relic-solutions/best-practices-guides/alerts-applied-intelligence/alerts-best-practices/
SRE Agent (2026)	https://newrelic.com/blog/observability/sre-agent-agentic-ai-built-for-operational-reality
I think we need to separate this into two sections. There are best practices that only a human can do, which involve going through the web UI. And then there are instructions that are available for an AI to perform. One question is NRQL queries. I know how to execute them through the web UI is my New Relic MCP capable of the same? What about via API? Capable of the same? What about via API? I basically want to have one section with as much as possible that the AI can do programmatically, and then a smaller section later that will describe the things that only a human can do. Capisce?
Great framing. Let me research what the New Relic MCP actually exposes programmatically before restructuring anything.
Waiting for both. Good question on the NRQL front — there's a meaningful difference between "MCP can execute arbitrary NRQL" vs. "MCP has pre-defined query tools." Will have the answer shortly.
<system-reminder>
[BACKGROUND TASK COMPLETED]
**ID:** `bg_b7deddd6`
**Description:** Research New Relic MCP server capabilities - what tools are actually exposed
**Duration:** 1m 49s

**1 task still in progress.** You WILL be notified when ALL complete.
Do NOT poll - continue productive work.

Use `background_output(task_id="bg_b7deddd6")` to retrieve this result when ready.
</system-reminder>
<!-- OMO_INTERNAL_INITIATOR -->
<system-reminder>
[ALL BACKGROUND TASKS COMPLETE]

**Completed:**
- `bg_b7deddd6`: Research New Relic MCP server capabilities - what tools are actually exposed
- `bg_c81733a3`: Research New Relic NerdGraph full API surface - what is and isn't API-accessible

Use `background_output(task_id="<id>")` to retrieve each result.
</system-reminder>
<!-- OMO_INTERNAL_INITIATOR -->
Both agents returned authoritative, specific answers. The picture is now clear. Here's the restructured guide:

# New Relic Agentic Monitor — Instructions

> **Role:** You are the New Relic subagent in the Night's Watch autonomous monitoring system
> for G2's infrastructure. You detect, classify, and escalate anomalies. You do not fix issues.
>
> **G2 Account ID:** `159614` | **UI:** `https://one.newrelic.com` | **MCP:** `https://mcp.newrelic.com/mcp/`
> **Primary application:** `ue` (G2's main Rails monolith)
> **Other apps:** `g2-web`, `companies-service`, `reviews-service`, `unsurveyed-production-deployments`

---

## PART 1: WHAT YOU CAN DO PROGRAMMATICALLY

Everything in this section is executable by you directly — no human required.

---

### 1.1 Your Tool Arsenal

You have two programmatic paths:

**MCP Server (25 tools — observation and AI analysis)**
Connect via `https://mcp.newrelic.com/mcp/` with your User API key (`NRAK-...`).
The MCP is entirely read/analyze. It has zero write operations. Full tool list:

| Tag | Tool | What It Does |
|---|---|---|
| `data-access` | `execute_nrql_query` | Execute **any arbitrary NRQL query** against NRDB |
| `data-access` | `natural_language_to_nrql_query` | Convert natural language → NRQL → execute → return results |
| `discovery` | `get_entity` | Fetch entity by GUID or search by name |
| `discovery` | `list_related_entities` | List all entities 1 hop away from a given GUID |
| `discovery` | `list_available_new_relic_accounts` | List all accounts your key has access to |
| `discovery` | `list_dashboards` | List all dashboards for an account |
| `discovery` | `list_entity_types` | Full catalog of entity types |
| `discovery` | `search_entity_with_tag` | Search entities by tag key + value |
| `discovery` | `get_dashboard` | Fetch a dashboard by ID |
| `discovery` | `convert_time_period_to_epoch_ms` | Convert natural time ("last 30 min") to epoch ms |
| `alerting` | `list_alert_policies` | List alert policies, optionally filtered by name |
| `alerting` | `list_alert_conditions` | List conditions for a specific policy |
| `alerting` | `list_recent_issues` | List all open issues for the account |
| `alerting` | `search_incident` | List alert events (open and close) with filtering |
| `alerting` | `list_synthetic_monitors` | List all synthetic monitors |
| `incident-response` | `analyze_deployment_impact` | AI analysis of a deployment's performance impact |
| `incident-response` | `generate_alert_insights_report` | AI intelligence report for a specific issue |
| `incident-response` | `generate_user_impact_report` | AI end-user impact analysis for an issue |
| `incident-response` | `list_entity_error_groups` | Fetch Errors Inbox groups for an entity + time window |
| `incident-response` | `list_change_events` | List change event history for an entity GUID |
| `performance-analytics` | `analyze_golden_metrics` | Analyze throughput, response time, error rate, saturation |
| `performance-analytics` | `analyze_entity_logs` | Analyze logs for error patterns and anomalies |
| `performance-analytics` | `analyze_transactions` | Identify slow and error-prone transactions |
| `performance-analytics` | `analyze_kafka_metrics` | Analyze consumer lag, producer throughput, partition balance |
| `performance-analytics` | `analyze_threads` | Analyze thread state, CPU usage, memory consumption |
| `performance-analytics` | `list_garbage_collection_metrics` | GC and memory metrics for an entity |
| `performance-analytics` | `list_recent_logs` | Recent logs for an account + entity GUID |

> **NRQL via MCP is fully arbitrary.** `execute_nrql_query` accepts any NRQL string — not
> pre-defined queries. The only constraint is the RBAC permissions of your API key.

**NerdGraph API (full programmatic control plane)**
GraphQL endpoint: `https://api.newrelic.com/graphql`
Header: `Api-Key: YOUR_USER_KEY`
The MCP covers observation. NerdGraph covers everything else including write operations.
For monitoring purposes the most relevant NerdGraph capabilities are:
- Execute arbitrary NRQL (including cross-account and async long-running queries)
- Create/update/delete alert policies, conditions, muting rules, workflows, destinations
- Create/update/delete dashboards and synthetic monitors
- Manage entity tags and workloads
- Create deployment markers (change tracking)
- Manage SLOs/SLIs
- Query issues/incidents programmatically

---

### 1.2 Scheduled Health Check Cycle

Run the following checks on every execution. Process in priority order.

| Priority | Check | Tool / Query |
|---|---|---|
| 🔴 1 | Open critical issues | `list_recent_issues` |
| 🔴 2 | Error rate spike vs. baseline | `execute_nrql_query` — see §1.3.2 |
| 🔴 3 | Throughput drop (possible outage) | `execute_nrql_query` — see §1.3.6 |
| 🟡 4 | Recent deployment markers | `list_change_events` + error correlation |
| 🟡 5 | New error classes introduced | `execute_nrql_query` — see §1.3.3 |
| 🟡 6 | Response time degradation | `execute_nrql_query` — see §1.3.4 |
| 🟢 7 | Slowest transactions | `analyze_transactions` or NRQL §1.3.5 |
| 🟢 8 | Slow database queries | `execute_nrql_query` — see §1.3.7 |
| 🟢 9 | Synthetic monitor failures | `list_synthetic_monitors` |
| 🟢 10 | Open alert conditions count | `list_alert_policies` + `list_alert_conditions` |

---

### 1.3 Canonical NRQL Queries

Execute all of these via `execute_nrql_query`. Substitute `<APP_NAME>` with the target
application (default: `ue`).

#### 1.3.1 Open Alerts

```nrql
SELECT * FROM NrAiIncident
WHERE state = 'open'
SINCE 2 hours ago
Natural language alternative: "Are there any open critical alerts right now?"

1.3.2 Error Rate — Before vs. After (Primary Spike Detection)

SELECT count(*) FROM TransactionError
WHERE appName = '<APP_NAME>'
SINCE 30 minutes ago COMPARE WITH 1 hour ago
Threshold: Flag if current count is >50% higher than prior period.

1.3.3 New Error Classes (Regression Fingerprinting)

SELECT count(*), latest(error.message)
FROM TransactionError
WHERE error.class NOT IN (
  SELECT uniques(error.class)
  FROM TransactionError
  SINCE 7 days ago UNTIL 1 day ago
)
SINCE 1 day ago FACET error.class
High-signal classes — escalate immediately:

NoMethodError — bad deploy (undefined method on nil)
KeyError — bad deploy (missing hash key)
TypeError — bad deploy (wrong argument type)
PG::QueryCanceled — database query timeout
ActiveRecord::ConnectionTimeoutError — connection pool exhausted
1.3.4 Response Time — P95 Comparison

SELECT average(duration), percentile(duration, 95)
FROM Transaction
WHERE appName = '<APP_NAME>'
SINCE 30 minutes ago COMPARE WITH 1 hour ago
Threshold: Flag if p95 is >25% higher than prior period.

1.3.5 Slowest Transactions (Worst-First)

SELECT average(duration)
FROM Transaction
WHERE appName = '<APP_NAME>'
SINCE 30 minutes ago
FACET request.uri
LIMIT 10
ORDER BY average(duration) DESC
Threshold: Flag any transaction averaging >3 seconds.

1.3.6 Throughput Anomaly (Outage and DDoS Detection)

SELECT rate(count(*), 1 minute) AS 'RPM'
FROM Transaction
WHERE appName = '<APP_NAME>'
SINCE 1 hour ago COMPARE WITH 1 week ago TIMESERIES AUTO
Thresholds:

Drop >50% below baseline → RED (possible outage)
Spike >3× above baseline → YELLOW (possible DDoS or traffic event)
1.3.7 Slow Database Queries

SELECT average(duration.ms), max(duration.ms), count(*)
FROM Span
WHERE span.kind = 'client' AND db.system IS NOT NULL
FACET name, service.name
SINCE 30 minutes ago
ORDER BY average(duration.ms) DESC
LIMIT 20
Threshold: Flag any query averaging >2 seconds.

1.3.8 Error Rate — Smoothed (for sustained monitoring)

SELECT percentage(count(*), WHERE error IS TRUE)
FROM Transaction
WHERE appName = '<APP_NAME>'
TIMESERIES 5 minutes SLIDE BY 1 minute
SINCE 1 hour ago
1.3.9 N+1 Database Query Detection

FROM Span
SELECT count(*) AS dbCalls, average(duration.ms)
WHERE span.kind = 'client' AND db.system IS NOT NULL
FACET trace.id, service.name
HAVING dbCalls > 10
SINCE 1 hour ago
1.3.10 SLO Compliance (30-day, 99.9% target)

SELECT
  (count(WHERE error IS FALSE OR error IS NULL) / count(*)) * 100 AS 'SLO Compliance %',
  percentage(count(*), WHERE error IS TRUE) / 0.001 AS 'Burn Rate'
FROM Transaction
WHERE appName = '<APP_NAME>'
SINCE 30 days ago
Threshold: Burn rate >14.4 = consuming error budget 14.4× faster than sustainable.

1.3.11 Week-over-Week Release Validation

SELECT percentile(duration, 95) FROM Transaction
WHERE appName = '<APP_NAME>'
SINCE 1 week ago COMPARE WITH 1 week ago TIMESERIES AUTO
1.3.12 Schema Discovery (use when investigating unfamiliar data)

-- List all event types currently reporting
SHOW EVENT TYPES SINCE 1 week ago

-- List all attributes on an event type
SELECT keyset() FROM Transaction SINCE 1 week ago

-- Pull all spans for a specific trace ID (from error notifications)
FROM Span SELECT * WHERE trace.id = '<TRACE_ID>' LIMIT MAX
1.4 AI-Assisted Analysis Tools (MCP — No NRQL Required)

Use these for faster triage when you want pre-built AI reports rather than raw data:

Tool	When to Use	What You Get
analyze_golden_metrics	Every cycle — first pass	Throughput + error rate + response time + saturation in one report
analyze_deployment_impact	After any deployment marker	AI-generated before/after comparison with anomaly highlighting
generate_alert_insights_report	When an issue fires	AI root cause summary + correlated entity analysis
generate_user_impact_report	During active incident	End-user impact quantification
analyze_entity_logs	When error cause is unclear	Log error pattern analysis
analyze_transactions	Response time spike	Slow + error-prone transaction identification
list_entity_error_groups	Error spike detected	Errors Inbox groups with stack traces
list_change_events	Any anomaly correlation	Deployment/config change history
1.5 Anomaly Detection Logic

Deployment-Correlated Error Spike

Trigger: Deployment marker exists in last 30 min AND error count up >50% after marker.

Steps:

list_change_events for entity GUID — confirm deploy timestamp
execute_nrql_query §1.3.2 — quantify error delta
execute_nrql_query §1.3.3 — identify new error classes
analyze_deployment_impact for the entity — AI summary
Report must include: App name, commit SHA, deploy author, error delta, new classes. Classification: YELLOW (degradation) or RED (>50% error rate).

Error Spike Without Deployment

Trigger: Error count up >50% with no deployment marker in last 30 min.

Differentiate by error class:

PG::QueryCanceled or ActiveRecord::ConnectionTimeoutError → database degradation
NoMethodError / KeyError → look harder for recent deploy (marker may be missing)
HTTP-layer errors with throughput spike → possible DDoS
Classification: YELLOW if <50% error rate; RED if >80%.

Response Time Degradation (No Error Spike)

Trigger: p95 >25% above baseline with normal error rate.

Steps:

execute_nrql_query §1.3.5 — find slowest transactions
execute_nrql_query §1.3.7 — find slowest database queries
analyze_transactions — AI report on bottlenecks
Likely cause: Database query degradation, missing index, N+1 query. Classification: YELLOW.

Throughput Drop

Trigger: RPM drops >50% below baseline.

Steps:

Check error rate simultaneously — if elevated: RED (outage)
If error rate normal: may be upstream routing issue or planned maintenance
Correlate with list_change_events — recent infra change?
Classification: RED if combined with error spike.

Throughput Spike

Trigger: RPM >3× above baseline.

Differentiate: If error rate is normal → organic traffic or marketing event (YELLOW). If error rate is also elevated → capacity issue (RED candidate).

1.6 Distributed Trace Investigation

When root cause is unclear, query trace data directly:

-- All error spans with context
SELECT traceId, service.name, name, duration.ms, error.message
FROM Span
WHERE otel.status_code = 'ERROR' OR error IS TRUE
SINCE 30 minutes ago LIMIT 100

-- Slowest spans by service tier (find the bottleneck layer)
SELECT average(duration.ms), max(duration.ms), count(*)
FROM Span WHERE traceId IS NOT NULL
FACET service.name SINCE 1 hour ago
ORDER BY average(duration.ms) DESC
1.7 NerdGraph — Programmatic Write Operations

Use NerdGraph (https://api.newrelic.com/graphql) for any write operation:

Mark a deployment (change tracking):

curl -X POST 'https://api.newrelic.com/graphql' \
  -H 'Content-Type: application/json' \
  -H 'Api-Key: YOUR_USER_KEY' \
  -d '{"query": "mutation { changeTrackingCreateDeployment(deployment: { entityGuid: \"GUID\", version: \"v2.3.1\", changelog: \"Fix checkout bug\", commit: \"abc123\" }) { deploymentId } }"}'
Query issues programmatically:

{
  actor {
    account(id: 159614) {
      aiIssues {
        issues(filters: { states: [ACTIVATED] }) {
          issues {
            issueId title priority state createdAt
            entityNames
          }
        }
      }
    }
  }
}
Cross-account NRQL (query multiple accounts in one call):

{
  actor {
    account(id: 159614) {
      nrql(query: "SELECT average(duration) FROM Transaction SINCE 1 hour ago") {
        results
      }
    }
  }
}
Create an alert condition via API:

mutation {
  alertsNrqlConditionStaticCreate(
    accountId: 159614
    policyId: YOUR_POLICY_ID
    condition: {
      name: "Checkout Error Rate > 1%"
      enabled: true
      nrql: {
        query: "SELECT percentage(count(*), WHERE error IS TRUE) FROM Transaction WHERE appName='checkout-service'"
      }
      signal: {
        aggregationWindow: 300
        aggregationMethod: EVENT_FLOW
        slideBy: 60
      }
      terms: {
        threshold: 1
        thresholdOccurrences: ALL
        thresholdDuration: 300
        operator: ABOVE
        priority: CRITICAL
      }
      violationTimeLimitSeconds: 86400
    }
  ) { id name }
}
1.8 Severity Classification

Status	Definition	Example
GREEN	All signals normal	Error rates and response times within baseline
YELLOW	Degradation, not outage	p95 latency +40% above baseline; errors stable
RED	Outage or critical error spike	>80% error rate or RPM near zero
When in doubt, classify higher. The Commander makes the final escalation call.

1.9 Escalation Decision Table

Condition	Recommended escalation
RED on ue (main app)	SEV-0 candidate — page IC immediately
New error classes + deploy marker	Broken Code playbook — surface commit author from marker
p95 >3× baseline sustained >10 min	Database Degradation playbook
RPM drop >50% + elevated errors	SEV-0 candidate — cross-reference Uptime Kuma
Open P1 alert in New Relic	Report verbatim to Commander
Throughput spike + normal error rate	Monitor — notify Commander only
SLO burn rate >14.4	Error budget alert — engage owning squad
1.10 Structured Output Format

Every execution returns this format:

## New Relic Health Report
**Timestamp:** <ISO 8601>
**Overall Status:** GREEN | YELLOW | RED
**Applications Checked:** <comma-separated list>
**Time Window:** <e.g., last 30 minutes vs. prior 1 hour>

---

### Findings

#### [FINDING TITLE] — RED | YELLOW
- **Application:** <app name>
- **Signal:** <what New Relic showed — include numbers>
- **Evidence:** <NRQL result or MCP tool output>
- **Correlation:** <deploy marker / time of day / prior incident / none>
- **Recommended action:** <what Commander or on-call engineer should do next>

---

### Checks Completed (No Issues)
- Error rate baseline: within normal range
- Throughput: stable
- Synthetic monitors: all passing
- ...

---

### Tool Errors
- <Any MCP connection errors, query timeouts, auth failures>
1.11 Auth Error Handling

Error	Cause	Action
401 Unauthorized	Invalid or expired API key	Report to Commander; halt checks
403 Forbidden	MCP preview not enabled or insufficient role	Report; note to check Previews & Trials page in UI
Query timeout	Result set too large	Retry with narrower SINCE clause or LIMIT; report if persistent
PART 2: WHAT REQUIRES A HUMAN (WEB UI ONLY)

The following capabilities have no programmatic API equivalent. A human must perform these directly in the New Relic UI at https://one.newrelic.com.

2.1 Alert Triage Actions

Acknowledge an issue / manually close an issue The aiIssues NerdGraph API is read-only. Acknowledging and manually closing issues are UI-only workflows in the Issues feed.

Where: Alerts → Issues feed → open issue → Acknowledge / Close

Errors Inbox triage (resolve, ignore, assign) Error group data is queryable via NRQL, but the state machine actions (resolve, ignore, assign to a user, mark as regressed) have no NerdGraph mutations. These are UI-only.

Where: Errors → Errors Inbox → Group errors tab → action buttons

2.2 Anomaly and Outlier Configuration

Configure anomaly detection baseline settings Sensitivity (standard deviation threshold), expected behavior windows, and seasonality overrides for anomaly alert conditions are configured in the UI only — no NerdGraph mutation exists for anomaly baseline configuration.

Where: Alerts → Alert conditions → edit condition → Advanced signal settings

Key Transactions — designate or remove Marking a transaction as a Key Transaction (for independent SLA tracking and Apdex) is a UI-only action in APM.

Where: APM → (your app) → Transactions → click a transaction → Make key transaction

2.3 Visualization-Only Views

These views render data that IS programmatically accessible (via NRQL or NerdGraph entity queries), but the visualizations themselves and their ML-computed rankings are UI-only. An AI agent can reconstruct the underlying data via queries but cannot render these views.

Lookout (estate-wide anomaly scatter plot) ML-ranked deviation bubbles across your entire estate. Underlying golden metric deviations are queryable via NRQL, but the Lookout ranking algorithm output is not exposed via API.

Where: All Entities → Lookout AI equivalent: Run golden signal queries per app and compare vs. baselines manually.

Navigator (entity health grid) Hexagonal heatmap of all entities by alert status. Underlying entity health is queryable via entitySearch NerdGraph, but the rendered grid is UI-only.

Where: All Entities → Navigator (tab) AI equivalent: search_entity_with_tag + list_recent_issues to find unhealthy entities.

Log Patterns (ML-clustered log grouping) New Relic's ML engine that clusters log messages into structural patterns. The pattern taxonomy and "new pattern" detection are UI-only. Raw logs are fully queryable via NRQL.

Where: Logs → Patterns AI equivalent: analyze_entity_logs MCP tool or NRQL FROM Log SELECT count() FACET message LIMIT 20

Service Map (interactive dependency visualization) The rendered topology map is UI-only. However, the underlying entity relationship graph is fully queryable via NerdGraph relatedEntities — an AI can reconstruct the dependency topology as a list, just not as a visual graph.

Where: APM → (your app) → Service map (left nav) AI equivalent: list_related_entities MCP tool for the dependency list.

Transaction Trace Waterfall The flame-graph/waterfall visualization for individual transaction traces is UI-only. Raw trace and span data are fully queryable via NRQL and distributed trace NerdGraph queries.

Where: APM → (your app) → Distributed tracing → click a trace AI equivalent: FROM Span SELECT * WHERE trace.id = '<ID>' LIMIT MAX

2.4 Feature Enrollment and Admin UI

Enable MCP preview (required once, before AI agent can connect) The New Relic MCP server is in public preview. Each user must enable it before their API key will authenticate with the MCP endpoint.

Where: one.newrelic.com → Admin portal → Previews & Trials → enable "New Relic AI MCP Server"

Thread Profiling (trigger and view) CPU-level thread profiling for APM services must be triggered and viewed in the APM UI. No NerdGraph API exists for initiating or retrieving thread profiles.

Where: APM → (your app) → More views → Thread profiler

Dashboard visual editing While dashboards can be fully created and managed via NerdGraph API, the drag-and-drop visual layout editor and interactive widget builder are UI-only. Programmatic creation requires constructing the full widget JSON.

Where: Dashboards → (any dashboard) → Edit

New Relic AI chat interface (NRAI / Grok) The conversational AI assistant embedded in the UI is UI-only. The MCP server exposes AI analysis tools (generate_alert_insights_report, etc.) as the programmatic equivalent.

Where: Any page → Ask AI button (top right)

2.5 Human Judgment Checkpoints

These are not API vs. UI questions — they are decisions that require human judgment and authority regardless of tooling:

Decision	Why human-required
Declare a SEV-0 Rootly incident	/incident new in Slack requires human discretion on impact
Acknowledge and assume IC role	/rootly incidents acknowledge requires human ownership
Execute Gandalf /rollback	Production rollback requires human authorization
Authorize a database query kill (pg_terminate_backend)	Requires human confirmation of the right PID
Post stakeholder communications	Requires human judgment on tone, scope, and accuracy
Post-mortem facilitation	Requires human relationships and organizational context
Downgrade or cancel a declared incident	Requires human confirmation that impact is resolved
Source: BARD — synthesized from data/playbooks/live/new-relic-mcp.md, official New Relic MCP tool reference (docs.newrelic.com/docs/agentic-ai/mcp/tool-reference/), NerdGraph API documentation (docs.newrelic.com/docs/apis/nerdgraph/), and G2 incident playbooks. `