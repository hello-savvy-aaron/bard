# Uptime Kuma Monitoring Migration & Optimization

**Project:** PE-398 - Migrate Uptime Kuma monitoring checks from PagerDuty to Rootly
**Owner:** Aaron Henderson
**Last Updated:** November 5, 2025

---

## What is Uptime Kuma?

Uptime Kuma is an open-source endpoint monitoring tool deployed in our Kubernetes cluster (tools account). It continuously monitors key application endpoints and triggers alerts when these endpoints become unreachable or return error responses.

**Key Capabilities:**
* Endpoint reachability monitoring (HTTP/HTTPS, ping)
* Expected HTTP status code validation
* Timeout and DNS failure detection
* SSL certificate expiration monitoring
* Response time tracking
* Retry logic to avoid false positives

**Current Integration:**
* PagerDuty (being migrated to Rootly)
* Slack (#staging-envs, #notable-errors)
* Self-hosted at uptime.tools.g2.com

---

## Executive Summary

**Migration Status:** ✅ **COMPLETE** - All 40+ monitors now sending to both PagerDuty and Rootly

---

## Deployment & Configuration

| Component | Details |
| --- | --- |
| **Location** | Kubernetes tools cluster |
| **Access** | VPN + internal auth (uptime.tools.g2.com) |
| **Persistence** | Stored in PVC (Persistent Volume Claim) |
| **Configuration** | Managed via Web UI |

---

## Current Inventory: Uptime Kuma Checks

### Production Checks (25 total)

**API & Integration Services**
* API Documentation
* API Syndication
* Tracking API

**Core Web Properties**
* HomePage (www.g2.com)
* Mirror-WWW (failover)
* MY G2 (my.g2.com)
* Profile
* Search
* Compare

**Business Logic Services**
* Buyer Intent
* Buyer Intent Queues
* Category
* Category Recommendor health Check
* Companies Service
* IP Enrichment Service

**Specialized Services**
* Monty AI
* Tracking Web
* Unsurvey Backend Web Liveness Check (/healthz/liveness)
* Unsurvey Backend Web Readiness Check (/healthz/readiness)
* Wellable Category Monitor
* Wellable Profile Monitor

**Certificate Monitoring** _(Candidate for consolidation)_
* CertExpTrack ai.g2.com domain
* CertExpTrack g2.com domain
* CertExpTrack production.g2.com domain
* CertExpTrack www.g2.com domain

### Staging Checks (9 total)

* Stage BuyerIntent
* Staging-1 Admin, API, My G2, www
* Staging-2 Admin, API, My G2, www

**Total Checks:** 34

---

## Migration Strategy

### Dual-Notification Approach

Rather than a cutover migration, we use a parallel notification strategy:

1. **Add Rootly webhook notification** to each check (alongside existing PagerDuty)
2. **Run in parallel** for validation period (24-48 hours minimum)
3. **Verify parity** between PagerDuty and Rootly alerting
4. **Remove PagerDuty notification** once confidence is established

**Status:** ✅ **COMPLETE** - All monitors successfully migrated and dual-sending

---

## Coverage Gap Analysis

**What New Relic Monitors (that Uptime Kuma doesn't):**
* Application performance metrics (response times, throughput)
* Error rates and specific error conditions
* Traffic anomalies and baseline deviations

**What Uptime Kuma Monitors (that New Relic doesn't):**
* External availability (uptime/downtime)
* SSL certificate expiration
* Service-level health checks (liveness/readiness)
* Staging environment availability

**Conclusion:** These are complementary monitoring systems. Both are needed.

---

## Optimization Opportunities

### 1. Certificate Monitoring Consolidation

**Recommendation:** Enable "TLS Certificate Check" on existing HTTPS monitors instead of 4 separate CertExpTrack monitors. Reduces check count from 34 to 30 while maintaining same coverage.

### 2. Coverage Gaps Identified

**Critical Missing Checks:**
1. **Analytics API** - Production service with no uptime monitoring
2. **UnSurvey Bot Runner** - Not monitored separately
3. **UE Admin** - Admin interface not explicitly monitored

---

## Migration Tracking

| Check Category | Count | Rootly Notification Added | Validated |
| --- | --- | --- | --- |
| Production Web | 9 | ✅ 9 | ✅ 9 |
| Production API/Services | 12 | ✅ 12 | ✅ 12 |
| Certificate Monitoring | 4 | ✅ 4 | ✅ 4 |
| Staging | 9 | ✅ 9 | ✅ 9 |
| **Total** | **34** | **✅ 34** | **✅ 34** |

---

## Recommendations by Priority

### Priority 1: Critical Actions

1. **Add Analytics API** monitoring check
2. **Consolidate certificate monitoring** from 4 checks to enabling cert checks on existing monitors
3. **Validate with UnSurvey squad** that current liveness+readiness checks are sufficient

### Priority 2: Squad Validation

Engage with each squad to validate monitoring coverage:
* **UnSurvey team**: Bot Runner monitoring needs?
* **Buyer Intent team**: Confirm 3 checks cover all endpoints
* **GDC/Data Science team**: Determine which services need uptime vs. job completion monitoring

---

## References

> See the consolidated reference index: [IC Prerequisites](../incidents/operations/prerequisites.md#reference)
