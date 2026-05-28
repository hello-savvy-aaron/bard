# P1 RCA: 500 Error on Teams Org Users Page

## Executive Summary

On November 26, 2025, customers were unable to access the "Users" page in their teams organization settings on myG2, encountering 500 errors when attempting to add users to G2 profiles. The issue was caused by a code change in PR #35990 that introduced a breaking change to user provisioning logic. The incident was initially classified as 911 severity but downgraded to Sev-1 after assessment. Resolution was achieved through a code fix that was merged and deployed within approximately 2 hours of detection.

**Severity:** 911 → Sev-1 (downgraded during incident)    
**Resolution Time:** \~2 hours from detection to resolution    
**Services Impacted:** myG2 Teams Organization User Management    
**Customer Impact:** Teams unable to add users to their G2 profiles, affecting Zeta, ON24, and other customers

---

## Timeline

**Nov 26, 09:13 AM CST** - Rootly created incident channel    
**09:14 AM** - Incident marked as in triage by Alex Rettberg    
**09:14 AM** - Alex Rettberg, Sara Frede, and AA-Ron added to channel    
**09:14 AM** - Status set to "In Triage"    
**09:14 AM** - GitHub commits reviewed - identified Mike Wheeler's commit 54c78af as recent change    
**09:15 AM** - Screen recording of error provided by Alex Rettberg    
**09:21 AM** - AA-Ron joined investigation    
**09:23 AM** - Error replication confirmed    
**09:27 AM** - High error volume identified in New Relic (large number!)    
**09:29 AM** - AA-Ron downgraded severity from 911 to Sev-1    
**09:30 AM** - Cross-reference to Slack discussion in another channel identified    
**09:33 AM** - Status changed to "Started", Travis added to channel    
**09:34 AM** - Investigation assigned to AA-Ron    
**09:41 AM** - Travis clarified he found correct New Relic error link, not related to issue    
**09:57 AM** - Himanshu identified as feature implementer, contacted (late hours for him)    
**10:09 AM** - AA-Ron investigating why sudden breakage with no recent code changes    
**10:16 AM** - Travis identified Mike's commit at 10:05 AM as the breaking change    
**10:17 AM** - Pull request for fix identified as in progress    
**10:18 AM** - Anna T reported issue affecting clients Zeta and ON24    
**10:20 AM** - AA-Ron confirmed code fix pending, estimated up to 1 hour after merge    
**11:02 AM** - Alex tested and confirmed fix working    
**11:03 AM** - Travis confirmed deployment at \~11:57 AM CST    
**11:05 AM** - Sara Frede and Anna T asked to verify    
**11:06 AM** - Anna T confirmed working    
**11:20 AM** - Incident status changed to "Closed"    
**12:01 PM** - Sara Frede confirmed working

**Total Duration:** \~2 hours from detection to resolution

---

## Root Cause

### Primary Cause: Breaking Change in User Provisioning Code

Mike Wheeler's commit 54c78af (PR #35990: "feat: Allow provisioning seats and credits at subscription") introduced a breaking change that caused 500 errors on the Teams Org Users page.

**Technical Details:**

* Commit: 54c78af7c613e24d323ef835d8966d66a2d066da
* Author: Michael Wheeler
* Time: 2025-11-26 10:40:20 -0500 (but merged at 10:05 AM)
* PR: #35990
* Repository: g2crowd/ue
* URL: [https://github.com/g2crowd/ue/commit/54c78af7c613e24d323ef835d8966d66a2d066da](https://github.com/g2crowd/ue/commit/54c78af7c613e24d323ef835d8966d66a2d066da)

**Why It Broke:**

* New feature for provisioning seats and credits at subscription level
* Logic change affected existing user management page
* Introduced incompatibility with current user provisioning flow
* Regression not caught in testing before merge


**Error Pattern:**

* Customers attempting to access `/teams/[org]/users` page
* 500 Internal Server Error triggered
* High volume of errors detected in New Relic
* Affected all teams attempting to manage users

---

## Impact

**Customer-Facing:**

* Teams completely unable to access Users page in myG2
* Blocked from adding users to G2 profiles
* Critical workflow for customer onboarding and user management disrupted
* Confirmed impact on at least Zeta and ON24 customers
* Potential impact on all teams attempting user management during incident window

**Business Impact:**

* Customer support tickets and escalations
* Blocked customer workflows for user provisioning
* Potential impact on new customer onboarding
* Trust impact from inability to perform basic admin functions

**Why Downgraded to Sev-1:**

* Issue was not affecting core [G2.com](http://G2.com) functionality
* Limited to teams org user management page
* Had been occurring for \~10 days without widespread escalation (initial assessment)
* Later clarified: actually broke at 10:05 AM, so relatively recent
* Workarounds potentially available through support

---

## Resolution

### Immediate Mitigation

**Code Fix by Mike Wheeler:**

* Fix coded and pull request created
* Code review and approval process
* Merged to production
* Deployed at approximately 11:57 AM CST
* Verified working by multiple team members

**Verification Process:**

* Alex Rettberg tested and confirmed working (11:02 AM)
* Anna T verified for affected customers Zeta and ON24 (11:06 AM)
* Sara Frede confirmed working (12:01 PM)

### Post-Resolution Actions

* Incident channel archived
* Jira issue SR-xxx created (auto-created by Rootly)
* Root cause analysis documented

---

## Contributing Factors

**Testing Gaps:**

* PR #35990 merged without catching regression in user management page
* Test coverage didn't include user provisioning page flow
* Integration testing didn't validate existing user management functionality

**Monitoring:**

* High error volume in New Relic
* Manual correlation required to identify breaking commit
* Initial New Relic link provided wasn't the correct error

**Communication:**

* Initial discussion happened in separate Slack channel (#general or team channel)
* Travis found correct error link separate from initial investigation
* Multiple channels of communication led to some confusion

**Deployment:**

* No feature flag or gradual rollout for provisioning changes
* Direct deployment to production
* No immediate rollback capability identified

---

## Action Items

### Immediate (Completed)

* ✅ Identify breaking commit (Travis - Completed Nov 26)
* ✅ Code fix implemented (Mike Wheeler - Completed Nov 26)
* ✅ Fix deployed to production (Mike Wheeler - Completed Nov 26 11:57 AM)
* ✅ Customer verification (Anna T, Sara Frede - Completed Nov 26)

### Short-term (Q4 2025)

* **\[INCOMPLETE\]** Add integration tests for user provisioning page (Engineering - Q4 2025)
* **\[INCOMPLETE\]** Review PR #35990 test coverage gaps (Engineering - Q4 2025)
* **\[INCOMPLETE\]** Document user management page dependencies (Engineering - Q4 2025)
* **\[INCOMPLETE\]** Improve New Relic error correlation tooling (SRE - Q4 2025)

### Long-term (Q1 2026)

* **\[INCOMPLETE\]** Implement feature flags for user provisioning changes (Platform - Q1 2026)
* **\[INCOMPLETE\]** Enhance regression testing for critical customer workflows (QA - Q1 2026)
* **\[INCOMPLETE\]** Add synthetic monitoring for teams org pages (SRE - Q1 2026)
* **\[INCOMPLETE\]** Review deployment process for high-impact changes (Engineering - Q1 2026)

---

## Related Incidents

* [2025-11-07 RCA: Reviews Showing No Text - Translation Job Backlog](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5146214434) - Different code deployment issue
* [2025-11-07 RCA: Review Links 500 Error](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5143396426) - Another 500 error incident

---

## Lessons Learned

**What Went Well:**

* Fast identification of breaking commit (within 1 hour)
* Quick code fix turnaround (\~1 hour from identification to deployment)
* Good collaboration between teams (SRE, Engineering, Customer Support)
* Proper severity assessment and downgrade when scope understood
* Multiple verification points before closing incident
* Clear communication in dedicated Slack channel

**What Could Be Improved:**

* Test coverage should have caught this regression before merge
* Need better tooling to quickly correlate errors to recent commits
* Consider feature flags for changes affecting critical user workflows
* Improve integration test coverage for user management flows
* Better synthetic monitoring for customer-facing admin pages

**Key Insights:**

* This incident highlights the need for comprehensive integration testing when modifying user provisioning logic
* Changes to subscription-level provisioning can have unexpected impacts on user management UI
* Quick commit identification was critical to fast resolution
* Having the original developer (Mike) available to fix was beneficial

**Recommendations:**

* Prioritize integration test improvements for user management workflows
* Implement pre-deployment checks for pages affected by provisioning changes
* Consider gradual rollout strategy for features touching multiple systems
* Add synthetic monitoring for critical admin workflows

---

**Incident:** [Rootly Incident](https://root.ly/a8ilrc)    
**Slack Channel:** #911-500-error-on-users-page-of-teams-org    
**GitHub PR:** [#35990](https://github.com/g2crowd/ue/pull/35990)    
**GitHub Commit:** [54c78af](https://github.com/g2crowd/ue/commit/54c78af7c613e24d323ef835d8966d66a2d066da)    
**Zoom Recording:** [Alex Rettberg's Clip 11/26/2025](https://g2dotcom.zoom.us/clips/share/uMzJP0k-Rq-ipE3HW3nfvA)

**Author:** Aaron Henderson | **Date:** Dec 11, 2025 | **Incident:** Nov 26, 2025
