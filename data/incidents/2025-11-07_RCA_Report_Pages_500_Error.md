# P2 RCA: Report Pages 500 Error - Method Visibility Issue

## Executive Summary

On November 7, 2025, report pages on [G2.com](http://G2.com) and My.G2 experienced 500 errors when users attempted to access them. The issue was caused by the `feature_question_percent` method not being public, preventing report pages from accessing necessary data. Fixed in approximately 1 hour by Aaron Henderson.

**Severity:** P2 | **Resolution Time:** ~1 hour    
**Services Impacted:** [G2.com](http://G2.com), My.G2    
**Customer Impact:** Users unable to access report pages

---

## Timeline

**Nov 7, 22:39 UTC (5:39 PM EST)** - Alert triggered from monitoring workflow    
**22:41 UTC** - Aaron Henderson joins incident channel    
**22:50 UTC** - Incident started, began investigation    
**22:52 UTC** - Michael joins to assist    
**23:30 UTC** - GitHub PR #35685 created and merged: "fix: Make feature_question_percent method public [NO-JIRA]"    
**23:58 UTC (6:58 PM EST)** - Fix deployed, incident resolved    
**Nov 8, 00:26 UTC** - Aaron Henderson confirmed as resolver    
**Nov 8, 23:58 UTC** - Incident Slack channel archived

**Total Duration:** ~1 hour 8 minutes

---

## Root Cause

The `feature_question_percent` method in the codebase was defined as private or protected, making it inaccessible to the report page rendering logic. When report pages attempted to call this method to calculate feature question percentages for display, the application threw a 500 Internal Server Error.

**Technical Details:**

* Method visibility issue in Ruby model or service class
* Report pages depend on `feature_question_percent` to display analytics data
* Method was not accessible from the controller or view layer

---

## Impact

**Customer-Facing:**

* Users unable to access any report pages on [G2.com](http://G2.com) and My.G2
* 500 error displayed instead of report data
* Affected all users attempting to view reports during the incident window

**Business Impact:**

* Temporary loss of analytics functionality
* Potential impact on customer decision-making
* Vendor customers unable to access their performance reports

---

## Resolution

**Immediate Fix:**

* Made `feature_question_percent` method public via GitHub PR #35685
* Deployed fix to production
* Verified resolution by retesting affected report pages

**Code Change:**

```ruby
# Before: method was private/protected
# After: method made public
def feature_question_percent
  # existing logic
end
```

**Verification:**

* Megan Miedema and Aaron Henderson tested report URLs
* Confirmed 500 errors no longer occurring
* Report pages rendering correctly with feature question data

---

## Contributing Factors

**Lack of Test Coverage:**

* No automated tests caught the visibility issue before deployment
* Missing integration tests for report page rendering with all required methods

**Deployment Process:**

* Code change that made the method private/protected was deployed without catching the downstream impact
* Insufficient pre-deployment testing of report functionality

**Monitoring Gaps:**

* Report page errors not immediately visible in synthetic monitoring
* Relied on user report (Megan) to detect the issue

---

## Action Items

* **[INCOMPLETE]** Add integration tests for report pages that verify all dependent methods are accessible (Engineering - Q4 2025)
* **[INCOMPLETE]** Review other private/protected methods that may be called from views/controllers (Code Review - Q4 2025)
* **[INCOMPLETE]** Add synthetic monitoring for report page rendering (Aaron - [PE-437](https://g2crowd.atlassian.net/browse/PE-437))
* **[INCOMPLETE]** Implement better error tracking for method visibility issues in New Relic (Platform - Q4 2025)
* **[INCOMPLETE]** Add pre-deployment smoke tests for critical user-facing pages including reports (DevOps - Q1 2026)

---

## Related Incidents

* [2025-10-30 RCA: Review Activity 500 Error](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5116166182) - Similar nil value handling issue
* [2025-08-27 RCA: MyG2 Infrastructure 500 Errors](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5116461062) - Multiple page failures

---

## Lessons Learned

**What Went Well:**

* Quick identification and fix deployment (~1 hour)
* Effective communication between reporter and resolver
* GitHub PR documented the exact fix applied

**What Could Be Improved:**

* Pre-deployment testing should catch method visibility issues
* Need better automated test coverage for report functionality
* Synthetic monitoring gaps for critical pages like reports

---

**Incident:** [Rootly Incident-44](https://rootly.com/account/incidents/44-500-error-on-report-pages)    
**Jira:** [SR-212](https://g2crowd.atlassian.net/browse/SR-212)    
**GitHub PR:** [#35685](https://github.com/g2crowd/ue/pull/35685)

**Author:** Aaron Henderson | **Date:** Nov 13, 2025 | **Incident:** Nov 7, 2025
