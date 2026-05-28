# P2 Root Cause Analysis: Application Performance Degradation Following Daylight Saving Time Transition

## Executive Summary

On November 3, 2025 at 02:00 CST (when Daylight Saving Time ended), G2's application infrastructure experienced significant performance degradation lasting approximately 24-36 hours. The incident manifested as increased latency across all database systems, elevated thread contention, and severely degraded response times.

**Time to Detection:** \~13 hours (DST at 02:00 CST, alert at 15:19 CST)    
**Time to Resolution:** \~24-36 hours      
**Root Cause Status:** ⚠️ UNCONFIRMED - Suspected time-handling issue

## Timeline of Events

**November 3, 2025 - 02:00 CST** - DST TRANSITION

* United States Daylight Saving Time ends
* Clocks "fall back" one hour (02:00 → 01:00)
* Creates one-hour period that occurs twice


**\~02:00 CST** - PERFORMANCE DEGRADATION BEGINS

* Database latency increases across all systems:

    * PostgreSQL, Elasticsearch, Redis, Memcached
    
* GVL (Global VM Lock) time increases
* Request queue latency climbs
* Application response times degrade


**November 2, 21:19 UTC (15:19 CST)** - INCIDENT DETECTED

* PagerDuty alert: "Profile timeout of 48000ms exceeded"
* Uptime Kuma monitoring reports timeouts


**21:21 UTC** - Aaron Henderson acknowledges alert

**November 3, 12:54 CST** - EVIDENCE GATHERING

* Dan Knox reviews New Relic metrics
* Confirms application performance issues
* No deployment occurred, no throughput change


**15:21 CST** - ROOT CAUSE HYPOTHESIS

* Patrick Arnett identifies DST correlation
* Posts: "Coincidence that it started right after DST ended?"


**November 4, 13:56 CST** - ANALYSIS COMPLETE

* Patrick Arnett and Tomas Caraccia confirm findings
* Metrics at 2am/1am CT spike:

    * Increased latency on all databases
    * Increased GVL lock time
    * Increased response times
    * Increased request queue latency
    
* **KEY FINDING**: Metrics normalized after next deployment

## Root Cause (UNCONFIRMED)

### The Problem

At the exact moment of DST transition (02:00 CST), all database systems experienced simultaneous latency increases, creating cascading performance degradation throughout the application stack.

**Observed Impact:**
* Database query latency: Significantly elevated
* GVL contention: Increased (Ruby thread blocking)
* Request queue latency: 10-20ms (from 1-2ms baseline)
* HTTP timeouts: 48+ seconds reported


### Why It Broke (Hypotheses)

1. **Time-Based Query Issue**: Database queries filtering by timestamp produced unexpected results or full table scans during the "repeated hour" (01:00-02:00 occurred twice)
2. **Cache Invalidation Cascade**: Time-based cache keys experienced mass invalidation during DST, causing cache thrashing
3. **Scheduled Job Collision**: Cron jobs using local time may have run twice, causing resource contention
4. **Connection Pool Issues**: Time-based connection management failed during ambiguous hour
5. **Index Performance**: Database indexes on timestamp columns degraded during DST

### Why It Wasn't Caught Earlier

1. **No DST-Specific Testing**: Application never tested against DST transitions
2. **13-Hour Detection Delay**: Low overnight traffic masked user impact
3. **No Database Latency Alerts**: Performance degradation not automatically detected
4. **Rootly Integration Failure**: Webhook didn't create incident, reducing visibility
5. **No Time-Zone Testing Strategy**: Time boundaries not systematically tested

### Critical Gap: Root Cause Unconfirmed

⚠️ **The actual mechanism remains unknown**:

* No code changes identified
* Deployment that "fixed" it was routine
* Issue may have self-resolved after 24-36 hours
* **Risk**: Could recur at next DST (March 9, 2026)

## Impact

**Services Impacted:** All G2 services (degraded performance)    
**Database Systems:** PostgreSQL, Elasticsearch, Redis, Memcached (all affected)    
**Performance Metrics:**
* Request queue latency: 10-20ms (from 1-2ms)
* Response times: 48+ second timeouts
* Database latency: Elevated across all systems
* GVL lock time: Increased

**Customer Impact:** Unknown - occurred during low-traffic period    
**Revenue Impact:** Unknown - performance degradation during overnight hours

## Resolution

### What Happened

Performance metrics normalized following a deployment on November 4, 2025.

**Unknown:**
* Whether deployment fixed the issue
* What in deployment resolved it
* Or if issue self-resolved coincidentally

**Possible Explanations:**
1. Deployment restarted servers, clearing bad state
2. Issue resolved naturally after full DST transition
3. Database statistics refreshed
4. Connection pools recycled

### Required Actions

Since root cause is unconfirmed, the following are CRITICAL:
1. **Deep dive investigation** before next DST
2. **Database latency alerting** implementation
3. **DST testing protocol** development
4. **Code audit** for time-handling issues
5. **Monitoring enhancement** for proactive detection

## Lessons Learned

1. **DST Transitions Break Production Systems** - Twice-yearly edge case that requires explicit design and testing
2. **Correlation ≠ Causation** - Strong temporal correlation but mechanism unconfirmed
3. **Performance Degradation Without Errors Hard to Detect** - No error spike, only latency
4. **Database Latency Should Be First-Class Metric** - All DBs affected simultaneously
5. **GVL Contention Is Symptom, Not Cause** - Downstream effect of database I/O wait
6. **Monitoring Integration Failures Compound Incidents** - Rootly webhook didn't fire
7. **Resolution Without Understanding Is Risky** - Metrics normalized but why unknown
8. **Overnight Issues Accumulate** - 13-hour delay due to low traffic period

## Action Items

### CRITICAL (Before March 9, 2026 DST)

[ac:task-list](#)  
[ac:task](#)  
[ac:task-id](#)1</ac:task-id>  
[ac:task-uuid](#)e4c8b7d1-3f2a-4e5c-9b4d-1a2c3d4e5f6a</ac:task-uuid>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Deep dive investigation into DST time handling (Engineering: Patrick/Tomas/Dan - Mid-Nov)</span></ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)2</ac:task-id>  
[ac:task-uuid](#)f5d6e7f8-9a0b-1c2d-3e4f-5a6b7c8d9e0f</ac:task-uuid>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Implement database latency alerting for PG, ES, Redis, Memcached (Aaron - End Nov)</span></ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)3</ac:task-id>  
[ac:task-uuid](#)a1b2c3d4-e5f6-7890-abcd-ef1234567890</ac:task-uuid>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Fix Rootly webhook integration (Aaron - This week)</span></ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)4</ac:task-id>  
[ac:task-uuid](#)b2c3d4e5-f678-90ab-cdef-123456789abc</ac:task-uuid>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Document Nov 2025 DST incident with metrics (Aaron - This week)</span></ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)5</ac:task-id>  
[ac:task-uuid](#)c3d4e5f6-7890-abcd-ef12-3456789abcde</ac:task-uuid>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Develop DST testing protocol (Engineering - Jan 2026)</span></ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)6</ac:task-id>  
[ac:task-uuid](#)d4e5f678-90ab-cdef-1234-56789abcdef0</ac:task-uuid>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Audit all time-dependent code (Engineering - Jan-Feb 2026)</span></ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)7</ac:task-id>  
[ac:task-uuid](#)e5f67890-abcd-ef12-3456-789abcdef012</ac:task-uuid>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Create DST runbook for March 2026 (Aaron + Engineering - Feb 2026)</span></ac:task-body>  
</ac:task>  
</ac:task-list>

### High Priority (Q1 2026)

[ac:task-list](#)  
[ac:task](#)  
[ac:task-id](#)8</ac:task-id>  
[ac:task-uuid](#)f6789abc-def0-1234-5678-9abcdef01234</ac:task-uuid>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Implement comprehensive time-zone automated tests (Engineering - Q1 2026)</span></ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)9</ac:task-id>  
[ac:task-uuid](#)g789abcd-ef01-2345-6789-abcdef012345</ac:task-uuid>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Enhance application instrumentation for time operations (Aaron + Platform - Q1 2026)</span></ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)10</ac:task-id>  
[ac:task-uuid](#)h890abcd-ef01-2345-6789-bcdef0123456</ac:task-uuid>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Refactor high-impact queries to UTC (Engineering - Q1-Q2 2026)</span></ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)11</ac:task-id>  
[ac:task-uuid](#)i901bcde-f012-3456-789a-cdef01234567</ac:task-uuid>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Implement performance monitoring dashboard (Aaron - Q1 2026)</span></ac:task-body>  
</ac:task>  
</ac:task-list>

### Strategic (Multi-quarter)

[ac:task-list](#)  
[ac:task](#)  
[ac:task-id](#)12</ac:task-id>  
[ac:task-uuid](#)j012cdef-0123-4567-89ab-def012345678</ac:task-uuid>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Establish time-handling standards (Engineering Leadership - Q1-Q2 2026)</span></ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)13</ac:task-id>  
[ac:task-uuid](#)k123def0-1234-5678-9abc-ef0123456789</ac:task-uuid>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Migrate to UTC-based time handling (Engineering - Q2 2026)</span></ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)14</ac:task-id>  
[ac:task-uuid](#)l234ef01-2345-6789-abcd-f01234567890</ac:task-uuid>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Implement distributed tracing (Platform - Q2 2026)</span></ac:task-body>  
</ac:task>  
</ac:task-list>

### Post-Incident Follow-up

[ac:task-list](#)  
[ac:task](#)  
[ac:task-id](#)15</ac:task-id>  
[ac:task-uuid](#)m345f012-3456-789a-bcde-012345678901</ac:task-uuid>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Quantify customer impact analysis (Aaron - This week)</span></ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)16</ac:task-id>  
[ac:task-uuid](#)n456012-3456-789a-bcde-f01234567890</ac:task-uuid>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Analyze deployment that resolved issue (Engineering - This week)</span></ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)17</ac:task-id>  
[ac:task-uuid](#)o567f012-3456-789a-bcde-012345678901</ac:task-uuid>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Export and archive all performance metrics from Nov 2-4 (Aaron - This week)</span></ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)18</ac:task-id>  
[ac:task-uuid](#)p678012-3456-789a-bcde-f01234567890</ac:task-uuid>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Schedule DST prep meeting for Feb 2026 (Aaron - Dec 2025)</span></ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)19</ac:task-id>  
[ac:task-uuid](#)q789f012-3456-789a-bcde-012345678901</ac:task-uuid>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Set calendar reminder for March 9, 2026 DST monitoring (Aaron - Feb 2026)</span></ac:task-body>  
</ac:task>  
</ac:task-list>

---

## Detailed Analysis

### Affected Systems

**All Database Systems Simultaneously:**

* PostgreSQL (primary application database)
* Elasticsearch (search and analytics)
* Redis (caching layer)
* Memcached (distributed caching)

**Application Layer:**
* Ruby application servers (increased GVL contention)
* Request queue (increased latency 10-20ms from 1-2ms)
* HTTP response times (48+ second timeouts)

### DST Transition Mechanics

When clocks "fall back" at 02:00:
* Hour from 01:00 to 02:00 occurs twice
* Creates timestamp ambiguity
* Systems must distinguish "first 01:30" from "second 01:30"

**Technical Implications:**
* Database queries with timestamp filters may duplicate or miss results
* Cache keys using timestamps become ambiguous
* Scheduled jobs may run twice or skip
* Log correlation becomes difficult

### Performance Metrics

**Request Queue Latency:**
* Baseline: 1-2ms
* During incident: 10-20ms average
* Post-resolution: 1-2ms


**Response Times:**
* Baseline: \[Unknown\]
* During incident: 48+ seconds (timeouts)
* Post-resolution: Normal

**Database Latency:**
* All systems elevated simultaneously
* Returned to normal after deployment

**GVL Lock Time:**
* Increased during incident
* Likely caused by database I/O wait
* Normalized post-deployment

### Resolution (Unclear Mechanism)

Metrics normalized after deployment on November 4, but:
* Deployment had no obvious DST-related fixes
* May have been coincidental timing
* Could have restarted servers, clearing bad state
* Root cause mechanism unknown

## Recommendations Summary

### Before March 9, 2026 DST (CRITICAL)

1. Deep dive investigation (Engineering - Mid-Nov)
2. Database latency alerting (Aaron - End Nov)
3. Fix Rootly webhook (Aaron - This week)
4. Document incident with metrics (Aaron - This week)
5. Develop DST testing protocol (Engineering - Jan 2026)
6. Audit time-dependent code (Engineering - Jan-Feb 2026)
7. Create DST runbook (Aaron + Engineering - Feb 2026)

### Q1 2026 Priorities

8. Comprehensive time-zone tests (Engineering)
9. Enhanced instrumentation (Aaron + Platform)
10. Migrate queries to UTC (Engineering)
11. Performance monitoring dashboard (Aaron)

### Strategic Initiatives

12. Time-handling standards (Engineering Leadership)
13. UTC migration across application (Engineering)
14. Distributed tracing implementation (Platform)

---

## Next DST Dates

⚠️ **March 9, 2026 at 02:00 CST** - Spring Forward (HIGH RISK)

* Time skips from 02:00 → 03:00
* Hour 02:00-03:00 does not exist
* Different failure mode than this incident

**November 1, 2026 at 02:00 CST** - Fall Back

* Same scenario as this incident

---

**Author:** Aaron Henderson (SRE, Platform Team)    
**Date:** November 5, 2025    
**Contributors:** Patrick Arnett, Tomas Caraccia, Dan Knox

**Monitoring:**

* New Relic: [https://onenr.io/0vwB0nK8Ejp](https://onenr.io/0vwB0nK8Ejp)
* PagerDuty: Incident logged
* Uptime Kuma: Alert triggered

⚠️ **WARNING**: Root cause UNCONFIRMED - Investigation required before next DST
