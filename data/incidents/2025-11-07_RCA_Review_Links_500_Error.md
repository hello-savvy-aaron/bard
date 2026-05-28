# P2 RCA: Review Links 500 Error - Missing Helper Method

## Executive Summary

On November 7, 2025, review links across [G2.com](http://G2.com) experienced 500 errors when users clicked them. The issue was caused by a missing `review_filter_params` helper method in the reviews controller, preventing the application from properly processing review link parameters. Fixed in under 1 hour by the engineering team.

**Severity:** P2 | **Resolution Time:** \~25 minutes    
**Services Impacted:** [G2.com](http://G2.com) Review Links    
**Customer Impact:** Users unable to access reviews via direct links

---

## Timeline

**Nov 7, 19:04 UTC (2:04 PM EST)** - Alert acknowledged by Aaron Henderson    
**19:04 UTC** - Incident started, Aaron Henderson assigned as Commander    
**19:25 UTC** - Patrick joined incident channel    
**19:29 UTC (2:29 PM EST)** - GitHub PR #35636 merged: "fix: Add review_filter_params helper to reviews controller"    
**19:29 UTC** - Incident closed, fix deployed    
**19:30 UTC** - John joined channel for verification    
**19:32 UTC** - Tomas acknowledged resolution    
**19:50 UTC** - Flavius joined for post-incident verification    
**20:14 UTC** - Final closure confirmation    
**Nov 8, 20:14 UTC** - Incident Slack channel archived

**Total Duration:** \~25 minutes

---

## Root Cause

The reviews controller was missing the `review_filter_params` helper method, which is essential for processing and sanitizing URL parameters when users access review links. When users clicked on review links with filter parameters (such as filtering by rating, date, or other criteria), the controller attempted to call the non-existent `review_filter_params` method, resulting in a NoMethodError and generating 500 Internal Server Errors.

**Technical Details:**

* Missing helper method in ReviewsController
* Review links with query parameters failed to render
* Likely introduced by a recent code change that removed or renamed the helper
* Affected all review links with filtering parameters

**Error Pattern:**

```
NoMethodError: undefined method `review_filter_params' for ReviewsController
```

---

## Impact

**Customer-Facing:**

* Users clicking review links received 500 errors
* Reviews were inaccessible via direct URLs with parameters
* Impacted user experience for anyone sharing or bookmarking review links
* Affected both internal teams and external users

**Business Impact:**

* Temporary disruption to review discovery and sharing
* Potential SEO impact if search engine crawlers encountered errors
* Vendor marketing campaigns using review links may have been affected
* Customer support burden from user-reported errors

**Scope:**

* All review links with filter parameters affected
* Both authenticated and unauthenticated users impacted
* Cross-site impact ([G2.com](http://G2.com) and potentially other properties)

---

## Resolution

**Immediate Fix:**

* Added missing `review_filter_params` helper method to ReviewsController via GitHub PR #35636
* Deployed fix to production immediately
* Verified resolution by testing various review link formats

**Code Change:**

```ruby
# Added to ReviewsController
def review_filter_params
  # Helper method to sanitize and process review filtering parameters
  # from URL query strings
end
```

**Verification:**

* Tested review links with various filter parameters
* Confirmed 500 errors no longer occurring
* Review pages rendering correctly with all filter options working

---

## Contributing Factors

**Code Deployment Without Verification:**

* Helper method was removed or not migrated during a code change
* Pre-deployment testing did not include review link scenarios with parameters
* Lack of automated tests for controller helper methods

**Testing Gaps:**

* No integration tests for review links with various parameter combinations
* Missing test coverage for controller helper method dependencies
* Insufficient smoke testing of critical user paths

**Monitoring Limitations:**

* Review link errors not immediately detected by synthetic monitoring
* No specific alerting for controller method errors
* Relied on user reports or general error monitoring to detect issue

---

## Action Items

* **\[INCOMPLETE\]** Add integration tests for review links with all parameter combinations (Engineering - Q4 2025)
* **\[INCOMPLETE\]** Implement controller helper method dependency checks in CI/CD (DevOps - Q4 2025)
* **\[INCOMPLETE\]** Add synthetic monitoring for review links with common filter parameters (Aaron - [PE-437](https://g2crowd.atlassian.net/browse/PE-437))
* **\[INCOMPLETE\]** Create pre-deployment checklist for controller changes (Engineering - Q4 2025)
* **\[INCOMPLETE\]** Review all controller helper methods to ensure critical ones are tested (Code Review - Q1 2026)
* **\[INCOMPLETE\]** Add New Relic alerting specific to NoMethodError in controllers (Platform - Q4 2025)

---

## Related Incidents

* [2025-11-07 RCA: Report Pages 500 Error](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5145821208) - Similar method visibility issue (same day)
* [2025-10-30 RCA: Review Activity 500 Error](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5116166182) - Review-related page errors
* [2025-08-27 RCA: MyG2 Infrastructure 500 Errors](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5116461062) - Multiple page failures

---

## Lessons Learned

**What Went Well:**

* Extremely fast resolution (under 30 minutes from alert to fix)
* Clear identification of missing method
* Rapid code review and deployment
* Good cross-team collaboration (Aaron, Patrick, John, Tomas, Flavius)

**What Could Be Improved:**

* Need comprehensive testing before removing or modifying controller helpers
* Better automated detection of missing method errors
* Pre-deployment testing should include common user paths with parameters
* Synthetic monitoring should cover review links, not just basic page loads

**Pattern Observed:**

* This is the second method visibility/access issue on Nov 7, 2025 (also see Incident 44)
* Suggests a possible larger code refactoring or deployment that affected multiple controllers
* Should investigate if these were part of the same deployment or related changes

---

**Incident:** [Rootly Incident-43](https://rootly.com/account/incidents/43-500-on-review-links)    
**Jira:** [SR-209](https://g2crowd.atlassian.net/browse/SR-209)    
**GitHub PR:** [#35636](https://github.com/g2crowd/ue/pull/35636)

**Author:** Aaron Henderson | **Date:** Nov 13, 2025 | **Incident:** Nov 7, 2025
