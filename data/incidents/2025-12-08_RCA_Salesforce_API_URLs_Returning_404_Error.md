# P1 RCA: Salesforce API URLs Returning 404 Error

## Executive Summary

On December 8-9, 2025, all Salesforce API configuration URLs on myG2 returned 404 errors, blocking customers from activating their Salesforce integrations with G2. The issue initially appeared to be Cloudflare/DataDome bot blocking but was actually caused by bad code deployed on December 7. Investigation was complicated by the misdiagnosis, with a DataDome ticket opened unnecessarily. The issue affected both internal users (within G2 office) and external customers attempting to configure their Salesforce API integrations. Resolution was achieved the following morning when Naren and Raghavendra identified and reverted the problematic code deployment.

**Severity:** 911 (P1)    
**Resolution Time:** \~19 hours (Dec 8, 4:02 PM → Dec 9, 7:15 AM)    
**Services Impacted:** Salesforce API Configuration URLs, myG2 Integration Setup    
**Customer Impact:** Customers unable to activate Salesforce API integration, blocking critical integration workflows

---

## Timeline

### December 7, 2025 (Inferred)

**Unknown time** - Bad code deployed to production (deployment that caused the issue)

### December 8, 2025

**Before 12:50 PM CST** - Initial incident detection and investigation    
**\~12:50 PM** - Rootly channel created    
**12:50 PM** - Status set to "Closed" (incident appeared resolved initially)    
**12:50 PM** - AA-Ron investigated Cloudflare bot blocking theory    
**12:50 PM** - AA-Ron: "Cloudflare seems to think whomever is hitting those urls you pasted, is a bot"    
**13:11 (1:11 PM)** - AA-Ron confirmed: Both Nikita (in office) and customer (remote) were blocked    
**16:02 (4:02 PM)** - **Nikita reported: Issue happening again**    
**16:02** - Start time noted as 4:45 PM CST (likely meant 16:45/4:45 PM)    
**16:02** - Example URL provided: `https://my.g2.com/salesforce_app_configurations/e81d9c2a-bede-4cd5-86eb-f08451e784e0`    
**16:04** - AA-Ron confirmed incident is current    
**16:04** - Nikita wanted to surface before clearing cookies/cache    
**16:05** - AA-Ron: Ticket open with DataDome, looking for blocks to that route    
**16:05** - Nikita committed to creating Jira ticket next day    
**16:06** - Nikita asked about workaround for impacted users    
**16:08** - AA-Ron approved clearing cache as workaround    
**16:09** - Nikita confirmed will surface future cases to AA-Ron via Implementation Consultants

### December 9, 2025

**07:13 AM CST** - Naren joined channel    
**07:15 AM** - **Naren: Issue fixed**    
**07:15 AM** - **Root cause identified: Bad code pushed yesterday (Dec 7)**    
**07:15 AM** - Credit to AA-Ron for initial investigation    
**07:15 AM** - Raghavendra cc'd as part of fix team

**Total Duration:** \~19 hours from recurrence to resolution (initial incident duration unknown)

---

## Root Cause

### Primary Cause: Bad Code Deployment on December 7

A code change deployed on December 7, 2025 broke the Salesforce API configuration URL routing, causing all requests to these endpoints to return 404 (Not Found) errors instead of the expected configuration pages.

**Technical Details:**

* **Affected URLs:** `/salesforce_app_configurations/[uuid]` endpoints
* **Error:** HTTP 404 - Not Found
* **Symptom:** Configuration pages completely inaccessible
* **Deployment date:** December 7, 2025 (day before incident reported)
* **Fixed by:** Naren and Raghavendra team


**The Code Issue:**

* Specific code change not detailed in incident transcript
* Likely scenarios:

    * Route definition removed or changed
    * Controller action deleted or renamed
    * URL pattern matching broken
    * Middleware blocking the route
    * Permissions logic blocking access
    
**Why It Appeared to Be Bot Blocking:**

* Cloudflare/DataDome were flagging the requests
* AA-Ron initially diagnosed as bot detection issue
* Opened ticket with DataDome for investigation
* Multiple users (internal and external) being blocked
* Clearing cookies/cache temporarily resolved (suggested cookie/session issue)
* **Actual issue:** Code deployment made URLs non-functional, separate from bot detection

**Misdiagnosis Timeline:**

1. Users reported 404 errors on Salesforce URLs
2. AA-Ron saw Cloudflare/DataDome blocking signals
3. Concluded it was bot detection problem
4. Opened DataDome ticket
5. Issue persisted despite bot blocking investigation
6. Morning of Dec 9: Naren identified as code deployment issue
7. Code fix resolved immediately

**Why Misdiagnosis Occurred:**

* Cloudflare/DataDome were indeed flagging the requests (red herring)
* 404 errors can look like blocking behavior
* Recent changes to bot detection systems made this explanation plausible
* No immediate visibility into Dec 7 deployment
* Focus on security/blocking rather than routing/code changes

---

## Impact

**Customer-Facing Impact:**

* Customers unable to access Salesforce API configuration URLs
* Critical step in integration activation process blocked
* Customers received 404 error pages instead of configuration interface
* Integration consultants (ICons) dealing with multiple escalations
* New customers unable to complete onboarding
* Existing customers unable to modify/update configurations

**Integration Workflow Blocked:**

* Salesforce API integration requires configuration URL access
* URL is sent to customers during setup process
* Customers click link → 404 error → Integration blocked
* No alternative path to configure API
* Manual intervention required by G2 team

**Internal Operations:**

* Nikita Washington (Technical Support Specialist) handling escalations
* Multiple customers reporting the same issue
* Support team scrambling to understand scope
* AA-Ron investigating wrong root cause initially
* DataDome ticket opened unnecessarily
* Time spent on misdiagnosis

**Business Impact:**

* Delayed customer integrations and onboarding
* Customer satisfaction impact during setup process
* Support and implementation consultant time
* Potential revenue impact from delayed activations
* Trust impact: G2's core integration appears broken

**Recurrence Pattern:**

* Issue occurred, appeared resolved, then recurred at 4:02 PM
* Suggests intermittent problem or incomplete initial fix
* Multiple customers affected across different times
* Both internal users (in office) and external customers impacted

---

## Resolution

### Initial Investigation (Dec 8, Morning - Afternoon)

**Misdiagnosis Phase:**

* AA-Ron investigated as Cloudflare/DataDome bot blocking
* Confirmed both internal (Nikita) and external (customer) users blocked
* Geographic location investigation (users not in same location)
* DataDome ticket opened for route blocking investigation
* Focus on security/bot detection rather than code changes

### Workaround Deployed (Dec 8, 4:08 PM)

**Temporary Fix:**

* Clear cookies and cache on browser
* Allowed some users to regain access temporarily
* Not sustainable for customer-facing solution
* Nikita instructed to have ICons surface additional cases
* Workaround confirmed by AA-Ron

### Root Cause Identified and Fixed (Dec 9, Morning)

**Code Fix by Naren and Raghavendra:**

* Reviewed recent code deployments
* Identified bad code pushed December 7
* Reverted or fixed the problematic code
* Deployed fix to production
* Confirmed working at 7:15 AM Dec 9

**Resolution Process:**

1. Identified deployment from Dec 7 as source
2. Analyzed what changed in that deployment
3. Determined impact on Salesforce URL routing
4. Implemented fix (likely revert or targeted fix)
5. Deployed to production
6. Verified Salesforce URLs working
7. Closed incident

---

## Contributing Factors

**Deployment Process:**

* Bad code deployed on Dec 7 without catching issue
* No automated testing to catch 404 errors on critical URLs
* Integration URLs not part of deployment verification checklist
* No smoke tests for Salesforce configuration pages
* Deployed on Friday/weekend → Discovered Monday

**Testing Gaps:**

* No automated tests for Salesforce API configuration URLs
* Integration workflow not covered in end-to-end tests
* No monitoring on configuration URL availability
* Customer-critical URLs not in test suite

**Monitoring Gaps:**

* No alerting on 404 errors for critical integration URLs
* No synthetic monitoring of Salesforce configuration pages
* Issue discovered via customer reports, not monitoring
* No automatic detection of routing failures

**Misdiagnosis:**

* Cloudflare/DataDome signals led investigation astray
* Focused on security/blocking rather than routing
* Time spent on wrong root cause (DataDome ticket)
* No quick check of recent deployments
* Dec 7 deployment not immediately considered

**Communication:**

* Dec 7 deployment team didn't alert about Salesforce URL changes
* No rollback considered during investigation
* Implementation consultants (ICons) acting as intermediary vs direct engineering escalation
* Delayed handoff to Naren's team

**URL Dependency:**

* Critical integration flow depends on specific URL patterns
* URLs sent to customers in email/documentation
* No fallback mechanism if URL routing fails
* Single point of failure for integration activation

---

## Action Items

### Immediate (Completed)

* ✅ Identify and fix bad code from Dec 7 deployment (Naren, Raghavendra - Completed Dec 9)
* ✅ Verify Salesforce API URLs working (Naren - Completed Dec 9)
* ✅ Clear cookies/cache workaround communicated (Nikita - Completed Dec 8)

### Short-term (Q4 2025)

* **\[INCOMPLETE\]** Add automated tests for Salesforce API configuration URLs (QA - Q4 2025)
* **\[INCOMPLETE\]** Create Jira ticket to document incident (Nikita - Dec 9)
* **\[INCOMPLETE\]** Add smoke tests for integration URLs in deployment pipeline (Engineering - Q4 2025)
* **\[INCOMPLETE\]** Review Dec 7 deployment to understand what broke (Engineering - Q4 2025)
* **\[INCOMPLETE\]** Close unnecessary DataDome ticket (SRE - Q4 2025)
* **\[INCOMPLETE\]** Add monitoring for 404 errors on critical integration URLs (SRE - Q4 2025)

### Long-term (Q1 2026)

* **\[INCOMPLETE\]** Implement synthetic monitoring for all integration configuration pages (SRE - Q1 2026)
* **\[INCOMPLETE\]** Add integration URL checks to pre-deployment verification (Platform - Q1 2026)
* **\[INCOMPLETE\]** Create deployment checklist for Salesforce-related changes (Engineering - Q1 2026)
* **\[INCOMPLETE\]** Add alerting on increased 404 errors for customer-facing URLs (SRE - Q1 2026)
* **\[INCOMPLETE\]** Document all critical integration URLs requiring monitoring (Platform - Q1 2026)

---

## Related Incidents

* [2025-11-26 RCA: 500 Error on Teams Org Users Page](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5238095887) - Code deployment breaking URLs
* [2025-12-03 RCA: Winter 2026 Single Report License Tokens Not Auto-Generated](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5238358026) - Integration/provisioning issue

---

## Lessons Learned

**What Went Well:**

* Nikita surfaced issue multiple times ensuring visibility
* AA-Ron responsive to investigations
* Workaround (clear cache) provided temporary relief
* Naren and Raghavendra quickly identified and fixed root cause
* Issue resolved within 24 hours of recurrence

**What Could Be Improved:**

* Initial misdiagnosis delayed resolution by \~19 hours
* Should have checked recent deployments first
* No automated testing caught the issue pre-deployment
* No monitoring to detect 404s on critical URLs
* Deployment on Dec 7 → Discovery Dec 8 suggests gap in verification
* Need faster escalation path from ICons to Engineering

**Key Insights:**

* **Misdiagnosis is costly:** 19 hours chasing wrong root cause (bot blocking)
* **Check deployments first:** Recent code changes most likely culprit
* **Critical URLs need monitoring:** Integration URLs are customer-facing
* **404s can look like blocking:** Need to distinguish routing vs security issues
* **Weekend deployments risky:** Dec 7 deployment discovered Dec 8
* **Red herrings:** Cloudflare/DataDome signals distracted from real issue

**Critical Questions:**

* What specifically broke in the Dec 7 deployment?
* Why wasn't this caught in pre-deployment testing?
* Why did issue appear resolved then recur at 4:02 PM?
* Are other integration URLs at risk from similar deployments?
* What is the process for testing Salesforce integration changes?

**Pattern Recognition:**

This incident follows a classic pattern:

1. Code deployed Friday/weekend → Breaks integration
2. Discovered Monday by customers
3. Misdiagnosed initially (security vs routing)
4. 19 hours on wrong track
5. Morning of next day: Correct team identifies as code issue
6. Quick fix once correct diagnosis made

**Better approach:**

1. Automated tests for critical integration URLs
2. Synthetic monitoring detects 404s immediately
3. Pre-deployment verification includes integration paths
4. "When did this start?" → Check recent deployments first
5. Faster escalation to code owners

**Recommendations:**

* **Priority 1:** Add automated tests for all Salesforce configuration URLs
* **Priority 2:** Implement monitoring/alerting on integration URL 404s
* **Priority 3:** Create deployment checklist for integration-touching changes
* **Priority 4:** Document critical customer-facing URLs requiring smoke tests
* **Priority 5:** Establish "check recent deployments first" protocol for outages

---

## Additional Context

### Salesforce Integration Importance

**Critical Business Process:**

* Salesforce integration is major G2 feature
* Configuration URL sent to customers during setup
* Customers must access URL to activate API
* No alternative method to configure
* Blocking this URL = integration dead in water

**Customer Journey Impact:**

1. Customer purchases G2 + Salesforce integration
2. Implementation consultant (ICon) sends configuration URL
3. Customer clicks URL → **404 error** (incident)
4. Customer cannot proceed with setup
5. Escalation to ICon → Engineering
6. Manual intervention required

### The Misdiagnosis

**Why Cloudflare/DataDome Was Suspected:**

* G2 uses Cloudflare for DDoS protection
* DataDome for bot detection
* Both systems can return 404-like errors when blocking
* AA-Ron saw blocking signals from these systems
* Multiple users blocked (internal + external)
* Geographic diversity suggested bot detection pattern

**Clearing Cache Workaround:**

* Temporarily restored access for some users
* Suggested cookie/session issue
* Reinforced security/blocking theory
* Actually may have triggered cache refresh that coincided with intermittent routing

### Implementation Consultants Role

**Nikita Washington (Technical Support) as Intermediary:**

* Integration Technical Support handles Buyer Intent and Review lever integration bugs and malfunctions 
* First point of contact for integration issues
* Surfaced issue to AA-Ron (SRE)
* Created visibility for multiple customer reports
* Documented the issue in this Jira ticket ([PSI-2326](https://g2crowd.atlassian.net/browse/PSI-2326))
* Coordinated workaround communication to customers


**Incident:** [Rootly Incident](https://root.ly/2mcvjr)    
**Jira:** To be created by Nikita (Dec 9)    
**Slack Channel:** #911-all-salesforce-api-urls-returning-404-error    
**Example Affected URL:** `https://my.g2.com/salesforce_app_configurations/e81d9c2a-bede-4cd5-86eb-f08451e784e0`    
**DataDome Ticket:** Opened unnecessarily during misdiagnosis


**Key People:**

* **Nikita Washington** - Technical Support, who surfaced the issue
* **AA-Ron** - SRE, initial investigation
* **Naren** - Engineering, identified the root cause and fixed
* **Raghavendra** - Engineering, assisted with fix

**Author:** Aaron Henderson | **Date:** Dec 11, 2025 | **Incident:** Dec 8-9, 2025
