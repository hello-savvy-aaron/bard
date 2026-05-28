# Incident Root Cause Analysis Summary

## Incident Types
- broken code
- database degradation
- third party outage
- osano config
- batch jobs
- reports
- automoderation
- configuration
- data quality
- infrastructure

---

## Incidents by Type

### 1. Broken Code (12 incidents)

Defects introduced via code changes (PRs, deployments, or logic errors).

- 2025-08-29: CTA Buttons Ad Blocker Issue — CTA button implementation triggering ad blocker filters.
- 2025-09-09: Admin Approval Status Display Bug — Backend flagging logic incorrectly displaying rejection text for pending reviews.
- 2025-09-09: Gift Card Claiming 500 Error — Gift card claiming service failure.
- 2025-09-30: AI Verification Timeout — AI verification service timeout/performance issue.
- 2025-10-29: Grid Reports 500 Error in myG2 — Cache key change bug (adding region_id caused 500 errors).
- 2025-11-07: Report Pages 500 Error — Method visibility issue (feature_question_percent was private/protected).
- 2025-11-07: Review Links 500 Error — Missing helper method (review_filter_params not defined).
- 2025-11-26: 500 Error on Teams Org Users Page — PR #35990 introduced breaking change to user provisioning logic.
- 2025-12-05: Logged In State Header Logo Improperly Sized — New dropdown menu added without elevate assets (CSS/JS) loaded on affected pages.
- 2026-01-19: myG2 Admin Pages Crashing — PR #36719 caused admin pages to crash for Buyer Intent customers.
- 2025-09-11: MyG2 Profile Page Errors — Root cause not documented.
- 2025-09-11: Seller Page Sorting Broken — Root cause not documented.

### 2. Batch Jobs (5 incidents)

Failures in background job processing (Sidekiq, Argo Workflows, or scheduled batch jobs).

- 2025-10-10: Grids Not Showing Sitewide — Grid scoring batch job failure (~70% of categories failed to score overnight).
- 2025-11-07: Reviews Showing No Text - Translation Job Backlog — Sidekiq translation job backlog left reviews without translated_title.
- 2025-12-03: Winter 2026 Gated Content Tokens Not Auto-Generated — Token generation jobs failed due to license validation change.
- 2025-12-03: Winter 2026 Single Report License Tokens Not Auto-Generated — Token generation jobs failed due to license validation change.
- 2025-12-03: Automod Not Approving or Rejecting Reviews — CSV processing logic incorrectly rejected reviews with empty rejection_reason.

### 3. Data Quality (5 incidents)

Issues with data completeness, accuracy, or processing.

- 2025-10-01: Nextiva Reviews Text Missing — Translation logic edge case causing review text not to render.
- 2025-10-03: Reviews Missing Fields — Data not populating for specific fields (likes, dislikes, benefits).
- 2025-10-21: Conference Review Collection — Email verification incompatibility blocking conference attendees.
- 2025-10-23: MP Stats Not Populating — Market Presence stats not populating in Analytics.
- 2025-11-14: Italian Language Pages 500 Error — Italian language enabled without complete translations (reports/badges missing).

### 4. Third Party Outage (5 incidents)

Failures or changes in external services or integrations.

- 2025-08-28: Support Portal Bad Gateway — Salesforce TPAL conflicts for users with both SF and customer accounts.
- 2025-08-31: 6Sense Social Link Cloudflare Error — Cloudflare rejecting complex UTM parameter strings from 6Sense marketing campaign (mobile user-agent specific).
- 2025-09-22: Anvil Domain Subscription Error — Anvil licensing/domain configuration issue.
- 2025-10-02: SAP Syndication Failure — Partner integration failure.
- 2026-01-22: G2 Events Not Syncing for SFDC — Salesforce Bulk API v38→v58 upgrade caused sync compatibility issues.

### 5. Configuration (3 incidents)

Misconfigurations in infrastructure or system settings.

- 2025-09-03: NGINX Infinite Redirect Issue — NGINX ingress annotation misconfiguration causing infinite redirect loops.
- 2025-09-22: Authentication Failure LinkedIn Google — Auth configuration issue.
- 2025-12-08: Salesforce API URLs Returning 404 Error — Bad code deployed broke Salesforce API configuration URL routing.

### 6. Database Degradation (3 incidents)

Performance issues or failures in database layers.

- 2025-10-07: Admin Approval Page Slowness — Elasticsearch performance degradation (queries taking 1-2 minutes).
- 2025-11-03: Performance Degradation DST Transition — All DBs (PG, ES, Redis, Memcached) degraded simultaneously at DST transition.
- 2026-03-01: Dotcom is Down — Missing Postgres index + table bloat on comparisons page caused full site outage.

### 7. Infrastructure (3 incidents)

Issues with underlying infrastructure or deployment systems.

- 2025-08-27: MyG2 Infrastructure 500 Errors — Shared infrastructure/service failure causing multiple MyG2 endpoints.
- 2025-11-17: data.g2.com 503 Errors — Karpenter evicted all 4 API pods during blue-green deployment.
- 2024-12: Prometheus Alerting Outage — Watchdog misconfigured + Prometheus disk full + prometheus-adapter missing RBAC.

### 8. Reports (2 incidents)

Issues specifically related to reporting or batch processing.

- 2025-12-03: Winter 2026 Gated Content Tokens Not Auto-Generated — Moved to Batch Jobs.
- 2025-12-03: Winter 2026 Single Report License Tokens Not Auto-Generated — Moved to Batch Jobs.

### 9. Osano Config (2 incidents)

Cookie consent or Osano-related configuration issues.

- 2025-09-03: Show More Buttons Not Working - EU Region — EU-specific Osano cookie consent rules or Cloudflare/Datadome blocking.
- 2025-11-04: sell.g2.com Navigation Outage — HubSpot script rules removed from Osano during cookie consent consolidation.

### 10. Automoderation (0 incidents)

Issues with automated review moderation systems.

*Note: Automoderation incidents have been reclassified as Batch Jobs.*

### 11. Unknown (5 incidents)

Root cause not documented or not investigated.

- 2025-09-18: Market Intelligence Tab Down
- 2025-09-23: Vendor Response Buttons Failure
- 2025-10-01: Category Page 404 Error
- 2025-10-30: Review Activity 500 Error

---

## Summary by Incident Type (Ranked by Frequency)

| Rank | Incident Type | Count | Percentage |
|------|--------------|-------|------------|
| 1 | Broken Code | 12 | 29% |
| 2 | Batch Jobs | 5 | 12% |
| 3 | Data Quality | 5 | 12% |
| 4 | Third Party Outage | 5 | 12% |
| 5 | Configuration | 3 | 7% |
| 6 | Database Degradation | 3 | 7% |
| 7 | Infrastructure | 3 | 7% |
| 8 | Reports | 2 | 5% |
| 9 | Osano Config | 2 | 5% |
| 10 | Unknown | 5 | 12% |

**Total: 42 incidents**
