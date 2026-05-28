# P1 RCA: Logged-In State Header Logo Improperly Sized (Recurring)

## Executive Summary

From December 5-10, 2025, G2 experienced a recurring UI bug where product logos in the logged-in state header were improperly sized, obscuring parts of the navigation and creating a poor user experience for product managers. The issue was caused by a new dropdown menu that was added without properly loading elevate assets on the page, compounded by CSS issues affecting multiple pages in myG2. The incident required multiple fixes across 5+ days as the same problem kept appearing on different pages, revealing a systemic issue with asset loading across the application. Initially questioned as not qualifying for 911 severity, the widespread and recurring nature ultimately justified the classification.

**Severity:** 911 (P1) - Initially questioned, later justified by widespread impact    
**Resolution Time:** 5+ days (Dec 5-10) with multiple recurrences    
**Services Impacted:** [G2.com](http://G2.com) logged-in user experience, myG2 navigation, product management pages    
**Customer Impact:** Product managers seeing oversized logos blocking navigation, poor UX across multiple critical pages

---

## Timeline

### December 5, 2025

**06:57 AM CST** - Rootly created incident channel    
**06:57 AM** - Dan Knox marked incident as in triage    
**06:59 AM** - AA-Ron joined channel    
**07:08 AM** - AA-Ron acknowledged alert about product logos taking over screen    
**07:15 AM** - AA-Ron questioned 911 severity, suggested moving to #sev1-bug-hub    
**08:22 AM** - Joseph joined channel    
**08:23 AM** - Joseph reported he merged a fix yesterday    
**09:07 AM** - AA-Ron asked if issue still broken    
**09:09 AM** - Joseph confirmed fixed on his end    
**09:11 AM** - AA-Ron closed incident, thanked Joseph    
**09:12 AM** - Status changed to "Started"    
**09:13 AM** - Status changed to "Resolved"    
**09:17 AM** - Joseph explained: new dropdown menu added, elevate assets not loaded    
**09:18 AM** - AA-Ron confirmed understanding for retro    
**10:07 AM** - Status changed to "Closed"    
**10:47 AM** - **Arpan reported still seeing the issue** (First recurrence)    
**10:54 AM** - Palmer Houchins confirmed issue on some pages but not others    
**11:01 AM** - **Status changed back to "Started"** (Incident reopened)    
**11:02 AM** - Arpan shared specific affected URLs    
**11:10 PM** - Status changed to "Closed"

### December 8, 2025

**09:07 AM CST** - Joseph said fix should be live soon    
**09:08 AM** - Arpan still seeing issue on all previously shared links    
**09:09 AM** - Joseph confirmed code being deployed, ETA \~20 minutes    
**09:59 AM** - Joseph confirmed should be good now    
**19:13 (7:13 PM)** - **Vidhey reported still seeing logos in report edit links** (Second recurrence)    
**19:47 (7:47 PM)** - Palmer confirmed widespread issue, asked about site-wide fix    
**21:01 (9:01 PM)** - AA-Ron assigned Deepan as incident commander    
**21:05 (9:05 PM)** - Deepan brought in Mohan Thanigaivelan, Vatsal    
**21:19 (9:19 PM)** - Vatsal brought in Naren for potential CSS issue investigation    
**23:38 (11:38 PM)** - Deepan requested update

### December 9, 2025

**00:18 AM CST (12:18 AM)** - Mohan: Team occupied first half, will debug now    
**02:03 AM** - Mohan confirmed team fixed the issue

### December 10, 2025

**12:29 PM CST** - **Palmer reported seeing issue on /compare#trending page** (Third recurrence)    
**12:53 PM** - AA-Ron initially thought fixed (not logged in)    
**12:54 PM** - AA-Ron confirmed issue still present when logged in    
**12:54 PM** - Palmer confirmed fixed on other pages but not this one    
**12:56 PM** - Joseph committed to comprehensive fix    
**14:38 (2:38 PM)** - **Arpan reported another affected page** (Fourth recurrence)

**Total Duration:** 5+ days with multiple recurrences across different pages

---

## Root Cause

### Primary Cause: Missing Elevate Assets on Pages with New Dropdown

A new dropdown menu was added to the logged-in user navigation, but the required "elevate assets" (CSS/JS for proper styling and sizing) were not loaded on all pages where the dropdown appeared.

**Technical Details:**

* New dropdown menu feature added to logged-in navigation
* Dropdown required specific CSS/styling assets ("elevate assets")
* Assets loaded on some pages but not others
* Pages without proper assets showed oversized product logos
* Logo images rendered at full size instead of constrained dimensions

**The Core Problem:**

* **Inconsistent asset loading:** Different page types had different asset loading strategies
* **No comprehensive audit:** New feature deployed without verifying all affected pages
* **CSS architecture issue:** Asset dependencies not clearly documented or enforced
* **Page-specific fixes required:** Each page type needed individual attention

### Secondary Cause: Broader CSS Issues in myG2

**Additional Context from Investigation (Dec 8):**

* Vatsal identified potential CSS issues affecting multiple pages in myG2
* Naren brought in to investigate CSS problems
* Suggests systemic issue beyond just the dropdown menu

**Pattern of Affected Pages:**

1. **Dec 5 Initial:** Multiple pages including product management pages
2. **Dec 5 Recurrence:**
    * `/add_product_requests/new`
    * `/report-quarters/winter-2026/status`
    * `/report-quarters/fall-2025/status`
    
3. **Dec 8 Recurrence:**
    * `/reports/grid-report-for-Marketing-Automation-winter-2026/report_products`
    
4. **Dec 10 Recurrence:**
    * `/compare#trending`
    * `/survey_responses/[id]/official_response/new`
    
**Why It Kept Recurring:**

* Initial fixes were page-specific rather than comprehensive
* No systematic approach to identify all affected pages
* Different page templates required individual fixes
* Lack of automated testing for UI consistency across pages
* No centralized asset management strategy

---

## Impact

**User Experience:**

* Product managers unable to properly navigate logged-in interface
* Oversized logos blocking navigation elements
* Inconsistent UI across different page types
* Confusion about which pages were fixed vs still broken
* Professional appearance degraded

**Affected User Groups:**

* Product managers managing products on G2
* Users accessing report status pages
* Users on product comparison pages
* Users submitting official responses to reviews
* Anyone logged in viewing affected pages

**Business Impact:**

* Poor user experience for paying customers (product managers)
* Multiple reports from internal stakeholders (Arpan, Palmer, Vidhey)
* Engineering team distracted over 5+ days
* Multiple code deployments required
* Reputation impact from recurring issue

**Scope Evolution:**

* Initially appeared to be single-page issue
* Revealed to affect 10+ different page types
* "Widespread" assessment by Palmer on Dec 8
* Required escalation to additional teams (Mohan's team)

**Why 911 Classification Was Appropriate:**

Despite AA-Ron's initial assessment that it didn't qualify as "widespread outage":

* Affected critical user workflows for product managers
* Recurring nature indicated systemic problem
* Multiple pages across different sections of site
* Required coordination across multiple engineering teams
* Impact duration of 5+ days

---

## Resolution

### Initial Fix Attempt (Dec 5)

**Joseph's First Fix:**

* Merged fix on Dec 4 (day before incident reported)
* Loaded elevate assets on initially identified pages
* Appeared to work on some pages
* Did not address all affected pages

### Second Fix Attempt (Dec 8 Morning)

**Joseph's Deployment:**

* Code deployed with \~20 minute ETA
* Fixed previously identified pages
* Still did not cover all page types

### Third Fix Attempt (Dec 9 Early Morning)

**Mohan's Team Fix:**

* Team debugged overnight
* Fixed report edit pages
* Targeted specific page templates

### Fourth Fix Attempt (Dec 10+)

**Joseph's Comprehensive Fix:**

* Committed to "more comprehensive fix"
* Intended to address systemic issue
* Scope expanded to cover all page types

### Recommended Final Solution

**What Was Needed (but unclear if implemented):**

1. **Site-wide asset audit:** Identify all pages that render logged-in navigation
2. **Centralized asset loading:** Ensure elevate assets load globally for logged-in users
3. **Template-level fix:** Apply fix at base template level rather than page-by-page
4. **Automated testing:** Add visual regression tests for header across all page types

---

## Contributing Factors

**Architecture Issues:**

* Inconsistent asset loading across different page types
* No centralized management of shared navigation assets
* Page-specific implementations of common UI elements
* Lack of global styling for logged-in navigation

**Development Process:**

* New feature (dropdown menu) deployed without comprehensive testing
* No checklist for pages to verify when adding navigation features
* Page-specific fixes instead of root cause resolution
* No automated UI testing to catch visual regressions

**Testing Gaps:**

* No visual regression testing for navigation changes
* Manual testing didn't cover all affected page types
* No systematic page inventory for navigation testing
* Logged-in vs logged-out testing not comprehensive

**Communication:**

* Initial severity assessment understated scope
* Multiple recurrences before escalating to additional teams
* Palmer had to explicitly ask about site-wide solution
* No clear ownership until Deepan assigned as incident commander

**Monitoring:**

* No automatic detection of UI layout issues
* Discovered through user reports, not monitoring
* No tracking of affected page types
* Multiple deployments without comprehensive verification

---

## Action Items

### Immediate (Completed)

* ✅ Initial fix for known affected pages (Joseph - Completed Dec 5)
* ✅ Second deployment for additional pages (Joseph - Completed Dec 8)
* ✅ Fix for report edit pages (Mohan's team - Completed Dec 9)
* ✅ Commit to comprehensive fix (Joseph - Dec 10)

### Short-term (Q4 2025)

* **\[INCOMPLETE\]** Complete comprehensive fix for all page types (Joseph - Q4 2025)
* **\[INCOMPLETE\]** Create inventory of all pages using logged-in navigation (Engineering - Q4 2025)
* **\[INCOMPLETE\]** Centralize elevate asset loading for all logged-in pages (Platform - Q4 2025)
* **\[INCOMPLETE\]** Add visual regression tests for navigation header (QA - Q4 2025)
* **\[INCOMPLETE\]** Document asset dependencies for navigation components (Engineering - Q4 2025)

### Long-term (Q1 2026)

* **\[INCOMPLETE\]** Implement global asset loading strategy (Platform - Q1 2026)
* **\[INCOMPLETE\]** Refactor navigation to use single template (Engineering - Q1 2026)
* **\[INCOMPLETE\]** Add automated visual testing for all page types (QA - Q1 2026)
* **\[INCOMPLETE\]** Create deployment checklist for navigation changes (Engineering - Q1 2026)
* **\[INCOMPLETE\]** Implement CSS architecture documentation and standards (Platform - Q1 2026)

---

## Related Incidents

* [2025-11-26 RCA: 500 Error on Teams Org Users Page](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5238095887) - Different UI/navigation issue
* [2025-11-07 RCA: Reviews Showing No Text - Translation Job Backlog](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5146214434) - Another recurring issue pattern

---

## Lessons Learned

**What Went Well:**

* Joseph quickly available and responsive throughout
* Multiple team members reporting issues helped identify scope
* Deepan effective as incident commander when assigned
* Mohan's team stepped in when needed
* Communication in dedicated Slack channel

**What Could Be Improved:**

* Initial severity assessment underestimated scope
* Page-by-page fixes instead of comprehensive solution
* No systematic approach to identify all affected pages
* Multiple deployments over 5 days instead of single comprehensive fix
* Lack of visual regression testing
* No automated detection of UI issues
* Should have asked "what's the comprehensive fix?" on Dec 5

**Key Insights:**

* **"Whack-a-mole" bug pattern:** Fixing individual pages instead of root cause
* **Severity can evolve:** What seems minor can reveal systemic issues
* **Ask Palmer's question early:** "Is there a way to just comb the entire site for this issue?"
* **UI bugs can be P1:** Poor user experience for paying customers matters
* **Architecture debt:** Inconsistent implementations across pages create maintenance burden

**Critical Questions Not Answered:**

* What's the total count of affected page types?
* Was a comprehensive fix ever completed?
* Why wasn't the dropdown deployment tested across all pages initially?
* Is there an inventory of all pages with logged-in navigation?
* What's the proper fix: centralized assets or per-page?

**Recommendations:**

* **Priority 1:** Complete comprehensive site-wide fix immediately
* **Priority 2:** Add visual regression testing for navigation changes
* **Priority 3:** Create page inventory and testing matrix for navigation
* **Priority 4:** Implement centralized asset loading strategy
* **Priority 5:** Establish "widespread UI bug" severity criteria

**Pattern Recognition:**

This incident exemplifies a common anti-pattern:

1. Bug reported → Quick page-specific fix
2. Bug reappears elsewhere → Another page-specific fix
3. Bug continues appearing → Escalate to more teams
4. Eventually: Need comprehensive solution

**Better approach:**

1. Bug reported → Understand scope across all pages
2. Identify root cause at architecture level
3. Implement comprehensive fix once
4. Add testing to prevent recurrence

---

**Incident:** [Rootly Incident](https://root.ly/hzbz9p)    
**Slack Channel:** #911-logged-in-state-header-logo-improperly-sized    
**Status:** Recurring issue over 5+ days, final resolution unclear

**Affected Pages (Partial List):**

* `/add_product_requests/new`
* `/report-quarters/winter-2026/status`
* `/report-quarters/fall-2025/status`
* `/reports/grid-report-for-Marketing-Automation-winter-2026/report_products`
* `/compare#trending`
* `/survey_responses/[id]/official_response/new`
* Multiple other logged-in pages (exact count unknown)

**Author:** Aaron Henderson | **Date:** Dec 11, 2025 | **Incident:** Dec 5-10, 2025
