---
source_incident: ""
source_title: "Database Degradation"
generated: 2026-03-27
last_updated: 2026-04-01
confluence_page_id: "6097109007"
version: "0.4"
owner: "Platform"
last_verified: 2026-04-01
---

# Database Degradation

---

## Is this playbook for you?

This playbook is for investigating database-related degradation.

You might be here because:

- Specific pages are slow but not all pages
- New Relic shows spiking transaction times on specific transactions
- Coralogix logs show timeout errors like `PG::QueryCanceled`
- Users report page spins or hangs rather than an instant error page

> 💡 **Key info:** Identify the **affected application and transaction**. New Relic APM is your first stop — it will show you exactly which query or endpoint is the bottleneck.

---

## 1️⃣ Step 1: Verify the outage

*Confirm the issue is real and understand its scope before escalating or acting.*

> 📝 **Note:** Dispatch an AI agent to investigate via the relevant MCPs (New Relic, Coralogix, Metabase) while you perform these manual verification steps.

### Check New Relic APM

Navigate to [New Relic APM](https://one.newrelic.com) and open your application:

1. **APM → ue application → Summary** — look for a response time spike (`ue` is G2's main Rails application; substitute the relevant app name if investigating another service)
2. **Transactions tab** — sort by most time consuming; the problem transaction jumps to the top
3. **Databases** — sort by most time consuming; shows the exact query and bottleneck

### Assess impact

Before engaging support, quickly scope the blast radius:

- Is the slowness limited to one transaction/endpoint, or is it application-wide?
- How many users are affected — all users, or only those hitting specific pages?
- Is the database itself degraded (all applications slow), or only one application?
- Is the issue getting worse over time, or stable?

---

## 2️⃣ Step 2: Engage support

*Get the right person involved immediately. Don't wait until investigation is complete.*

> 📋 **See also:** [Engage Support](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122078231/Engage+Support) — how to find the owner, what to say, where to communicate, and update cadence.

For database degradation specifically, the owner is the squad that owns the slow endpoint — not the platform team.  Share the slow transaction name, the affected endpoint URL, and the New Relic Transactions link with them so they can act without waiting for more context.

Note:

---

## 3️⃣ Step 3: Investigate

*Gather the information the resolver needs to diagnose root cause.*

> ⚠️ **Timebox:** Unless you discover the cause within the first few minutes, and feel confident you can resolve it, it is a good idea to reach out to the Platform team right away.  They will be happy to assist. #platform or #platform-architecture

| 🔧 | Method | How | When to use |
|---|---|---|---|
| 1 | **New Relic APM** | APM → app → Transactions tab (sort by most time consuming) → Databases tab | First stop — pinpoints the slow query and endpoint without touching the database |
| 2 | **Coralogix** | Filter by application (typically `ue`); look for `PG::QueryCanceled`, `ActiveRecord::ConnectionTimeoutError` | Confirms timeout errors and slow query warnings from the app layer |
| 3 | **Metabase (web UI)** | Navigate to [metrics.g2.com](https://metrics.g2.com) → SQL editor; query the reader replica |
| 4 | **AI via Metabase MCP** | Connect Metabase MCP; ask agent to run queries iteratively | Iterative investigation without writing raw SQL — see [Metabase MCP Setup](../../mcps/metabase-mcp.md) |

> 📝 **Note:** Methods 3–4 connect to the **reader replica**. Vacuum stats, EXPLAIN ANALYZE plans, and connection activity may not reflect the writer — if it looks fine there, it may still be broken on the writer.

### Possible issues

| Issue | How to check | How to fix |
|---|---|---|
| Missing index | Check `pg_stat_user_tables` | Create index via migration |
| Long-running query | Check `pg_stat_activity` | Escalate to infrastructure — see note below |
| Needs vacuum | Check vacuum status | Run VACUUM |
| Bad explain plan | Use `EXPLAIN ANALYZE` | Add indexes, rewrite query |

> ⚠️ **Warning:** Do not terminate long-running queries yourself. Killing a query without understanding the surrounding context can break transactional guarantees, leave data in a partial state, or disrupt other business-critical processes. **Escalate to a platform engineer** — they can assess the full impact before deciding whether to terminate.

---

## 4️⃣ Step 4: Remediate

*Apply the fix based on root cause. Use the appropriate method below.*

### Bad explain plan analysis

```sql
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT) SELECT ...
```

Look for:

- **Sequential scans** — missing index on filtered columns
- **High cost numbers** — compare against similar queries
- **Nested loop joins** — rewrite the query with explicit JOIN ordering or hints
- **N+1 queries** — detected as many small identical queries; fix at the ORM level (e.g., use `includes`/`eager_load` in ActiveRecord)
- **Missing rows estimate** — stale statistics; run ANALYZE

### Missing index

> ⚠️ **Warning:** Creating indexes on production should be coordinated with the code owner and infrastructure. Prefer creating indexes through a migration PR rather than running DDL directly.

```sql
-- Standard index
CREATE INDEX CONCURRENTLY idx_table_column ON table_name(column_name);

-- Composite index for multi-column WHERE clauses
CREATE INDEX CONCURRENTLY idx_table_multi ON table_name(col1, col2);

-- Partial index for active records only
CREATE INDEX CONCURRENTLY idx_table_active ON table_name(id) WHERE status = 'active';
```

> 📝 **Note:** Always use `CONCURRENTLY` to avoid locking the table.

### Long-running query

Use this query to **identify** long-running queries — then escalate to infrastructure:

```sql
-- Find long-running queries
SELECT pid, now() - query_start AS duration, query, usename
FROM pg_stat_activity
WHERE state = 'active'
AND query_start < now() - interval '5 seconds';
```

**What to look for:**

- **Normal:** Few or no active queries older than 5 seconds
- **Abnormal:** One or more queries running for minutes with high duration; `usename` and `query` columns help identify the source
- **Critical:** Dozens of long-running queries or queries blocking other queries (connection pool exhaustion)

> ⚠️ **Do not kill queries yourself.** Share the output of this query with an infrastructure engineer (Tomas, Flavius) and let them decide whether to terminate. Terminating without understanding the context can break transactional guarantees or leave data in a partial state.

### Vacuum

```sql
-- Check vacuum status
SELECT schemaname, relname, last_autovacuum, last_autoanalyze
FROM pg_stat_user_tables
ORDER BY last_autovacuum DESC NULLS LAST;

-- Non-blocking
VACUUM ANALYZE table_name;

-- Reclaim all space (requires exclusive lock — schedule during maintenance)
VACUUM FULL table_name;
```

- `VACUUM` — reclaim space after many deletes/updates
- `VACUUM ANALYZE` — reclaim space and update statistics
- `VACUUM FULL` — reclaim all space; requires exclusive lock — **coordinate with infrastructure before running**

---

## 5️⃣ Step 5: Verify the fix

*Confirm the issue is resolved before declaring done.*

| Check | Tool | Threshold |
|---|---|---|
| Response times returned to pre-incident level | New Relic APM → Transactions | p95 response time within normal range for ≥10 minutes |
| No new timeout errors | Coralogix | Zero `PG::QueryCanceled` or `ConnectionTimeoutError` in last 15 minutes |
| Affected pages load normally | Browser | Pages load without spin or hang |
| Database query performance stable | New Relic APM → Databases | Slow query no longer appears in "most time consuming" |

> 📝 **Note:** Monitor for at least 15 minutes after the fix. Database issues can appear resolved during low-traffic periods and resurface when traffic picks up.

---

## 6️⃣ Step 6: Wrap up

> 📋 **See also:** [Incident Resolution](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6121947153/Incident+Resolution) — the shared wrap-up procedure covering Rootly close-out, stakeholder comms, follow-up tickets, and post-mortem assessment.

Database-specific items to complete before or alongside that checklist:

- [ ] If the fix was a stopgap (e.g., an index created manually, a query terminated by infrastructure): open a Jira ticket to make it permanent via a proper migration
- [ ] Confirm any manually-created indexes are reflected in the migration history
- [ ] Note whether the root cause was a missing index, bad explain plan, long-running query, or vacuum issue — document it in the Rootly incident for post-mortem context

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

> See the consolidated reference index: [IC Prerequisites](../shared/prerequisites.md#reference)
