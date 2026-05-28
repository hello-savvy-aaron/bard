# RCA: Dot Com Down — Database Performance Degradation on Comparisons Page

## Executive Summary

On March 1, 2026, <custom data-type="smartlink" data-id="id-0">http://g2.com</custom>  became fully unreachable due to a database performance degradation on the comparisons page. The root cause was a missing Postgres index combined with table bloat on a high-traffic query path in the `ue` application. As traffic hit the comparisons page, the query degraded from tolerable sequential scans to a critical bottleneck that consumed database connections and CPU, cascading into full site unavailability. Patrick Arnett identified the issue, vacuumed the affected table, created the missing index, and merged a code-level query optimization (MR #37564). The incident was mitigated within \~70 minutes of initial detection.

**Severity:** SEV1 — Site fully unreachable **Resolution Time:** \~70 minutes (10:30 AM → 11:43 AM MST) **Time from Degradation to Detection:** Unknown — degradation likely began minutes before full outage triggered alerting **Services Impacted:** <custom data-type="smartlink" data-id="id-1">http://g2.com</custom>  — comparisons page query path cascading to full site unavailability **Rootly:** Dot Com is Down incident | **Repo:** g2crowd/ue (MR #37564) **Commander:** Aaron Henderson **Resolver:** Patrick Arnett **Slack Channel:** Rootly incident channel

## Timeline

* **Mar 1, 10:30:25 AM MST** — Tomas Caraccia creates incident in Rootly, triage initiated
* **Mar 1, 10:30:57 AM MST** — Alert triggered at High urgency, escalation path engaged automatically
* **Mar 1, 10:30:59 AM MST** — SRE Primary (Aaron Henderson) paged via text, call, email, push notification
* **Mar 1, 10:35:59 AM MST** — SRE Backup (Tomas Caraccia) paged via text, call, email, push notification (Level 2 escalation)
* **Mar 1, 10:36:09 AM MST** — Tomas Caraccia acknowledges alert via mobile
* **Mar 1, 10:55:08 AM MST** — Aaron Henderson takes Commander role, incident marked as started
* **Mar 1, 11:00 AM MST** — Investigation via New Relic APM identifies DB performance on comparisons page as root cause. Patrick Arnett pulled in as Resolver
* **Mar 1, 11:34:58 AM MST** — Patrick opens MR #37564 on branch `fix/comparisons-page-db-performance` in g2crowd/ue
* **Mar 1, 11:41:09 AM MST** — Incident mitigated — Patrick vacuumed the DB and created the missing index
* **Mar 1, 11:42:34 AM MST** — Alert resolved via Rootly Web UI, incident auto-resolved
* **Mar 1, 11:43:17 AM MST** — Incident formally closed
* **Mar 1, 11:53:56 AM MST** — MR #37564 merged to main — permanent code fix deployed

## Root Cause

The comparisons page on <custom data-type="smartlink" data-id="id-2">http://g2.com</custom>  executed a database query against a Postgres table that lacked an appropriate index on the columns used in the WHERE clause and JOIN conditions. The query likely performed acceptably at lower data volumes but degraded as the table grew. When traffic volume hit a tipping point, the database resorted to sequential scans that consumed available connections and CPU.

Compounding the issue, the table had accumulated significant dead tuple bloat because autovacuum had not run recently enough to keep pace with write volume. The combination of missing index + bloated table turned a slow query into a site-down event.

There was no proactive alerting on query latency or sequential scan rates for this endpoint. The degradation was only detected when the site became fully unreachable, not when query performance first started climbing.

## Impact

* <custom data-type="smartlink" data-id="id-3">http://g2.com</custom>  was fully unreachable for all users for approximately 70 minutes
* The comparisons page was the primary source of degradation, with slow queries cascading into broader site unavailability
* No data loss occurred and no customer data was exposed
* Unknown number of users affected during the outage window

## Resolution

Patrick Arnett identified the root cause via New Relic APM (high query duration on the comparisons page transaction). He ran `VACUUM ANALYZE` on the affected table to reclaim dead tuple space and update planner statistics, then created the missing index using `CREATE INDEX CONCURRENTLY` to avoid table locks.

The permanent fix was a code-level query optimization in the `ue` application, merged via MR #37564 on branch `fix/comparisons-page-db-performance`. The migration includes the index creation to ensure it persists across environments.

## Action Items

1. Add New Relic alert on comparisons page endpoint latency with > 2s threshold (SRE — Aaron Henderson)
2. Audit other high-traffic pages for missing indexes using `pg_stat_user_tables` sequential scan ratios (Engineering — Patrick Arnett)
3. Review and tune autovacuum settings for high-write tables to prevent bloat accumulation (Platform)
4. Add proactive monitoring for sequential scan count spikes across production Postgres tables (SRE — Aaron Henderson)
5. Create incident playbook for DB performance degradation pattern — documented in Rootly (SRE — Aaron Henderson) ✅

**Author:** Aaron Henderson | **Date:** March 25, 2026 | **Incident:** March 1, 2026
