# P1 RCA: Winter 2026 Gated Content Tokens Not Auto-Generated for Single Report Licenses

## Executive Summary

On December 3, 2025, approximately 270+ customers with single report licenses did not receive their Winter 2026 gated content tokens through the automatic generation process that should have run at midnight. The issue was caused by a validation check in the token generation system that required a "Basic" access license, which was removed during the September 2025 pricing and packaging restructure. Category-wide content subscriptions worked correctly, while single report licenses failed validation. Resolution required manual provisioning by the Data Ops team for all affected customers, completed within \~15 hours of detection.

**Severity:** 911 (P1)    
**Resolution Time:** \~15 hours from detection to manual remediation    
**Services Impacted:** Gated Content Token Generation, Winter 2026 Report Access    
**Customer Impact:** 270+ customers unable to access their licensed Winter 2026 reports despite receiving release notifications

---

## Timeline

**Dec 3, 14:55 CST (2:55 PM)** - Rootly created incident channel    
**14:55** - Jonathan Love marked incident as in triage    
**14:56** - AA-Ron acknowledged alert    
**14:56** - GitHub commits reviewed (past 4 hours)    
**14:57** - Call scheduled between AA-Ron and Jonathan    
**15:04** - fbuzila joined channel    
**15:15** - Customer list shared: 270+ affected product licenses    
**15:31** - cheddar joined investigation    
**15:36** - AA-Ron created GATED_CONTENT_TOKEN_GENERATION.md documentation    
**15:42** - **Critical finding:** 4 dead GenerateReportTokens jobs in Sidekiq complaining about access license issue    
**15:44** - Jonathan questioned if 1-2 cases breaking entire job    
**15:46** - AA-Ron approved manual token provisioning workaround for urgent cases    
**15:56** - AA-Ron requested hold on manual provisioning (could complicate fix)    
**15:57** - Jonathan sent follow-up to teams to hold off on one-off provisioning    
**16:24** - **Root cause identified:** Token generation requires Base access license, removed in September pricing restructure    
**16:28** - PR from 9 months ago (Mohan) identified regarding token rollover (ITS-261)    
**16:46** - AA-Ron investigating customer license structure    
**17:03** - Fix identified, root cause confirmed (with credit to cheddar)    
**17:38** - Mohan Thanigaivelan added to channel    
**17:48** - Incident status: Started → Mitigated    
**17:48** - Incident summary documented by AA-Ron    
**23:38** - Note added: 4 dead Sidekiq jobs failing for different reason

**Dec 4, 04:51 CST** - Mohan explained Salesforce checking issue and ITS long-term fix plan    
**04:51** - Mani and himanshu added to channel    
**05:45** - Jonathan confirmed Data Ops team manually provisioning    
**05:53** - **Data Ops completed manual provisioning for all affected customers**    
**06:01** - Mohan provided additional context on fragile logic and long-term fix    
**10:10** - Incident status changed to "Closed"    
**10:40** - Jonathan requesting additional product list for follow-up investigation

**Total Duration:** \~19 hours from detection to closure (including overnight manual remediation)

---

## Root Cause

### Primary Cause: licensing Validation Logic Incompatible with New Pricing Structure

The automatic token generation system (`GenerateReportTokensJob`) contains a validation check that requires customers to have an `AccessLicenses::Basic` license. In September 2025, G2's pricing and packaging were restructured, and the Basic access license tier was removed entirely and replaced with Enterprise/Professional licenses. Single report license customers no longer had the Basic license, causing the validation to fail and preventing token generation.

**Technical Details:**

**The Validation Code:**

```ruby
validate do
  next if access_licenses.size.positive?
  errors.add(:base, 'product does not have access to reports for this category')
end
```

This validation checked for the presence of ANY access license (specifically looking for `AccessLicenses::Basic`), but after the September restructure, single report customers had:

* No Basic license (removed)
* Single report licenses (specific to individual reports)
* Either Enterprise or Professional licenses (new tiers)

**Token Generation Logic (from 9 months ago - ITS-261):**

Original approach (March 2025):

1. Check if vendor purchased **base license**
2. Check if vendor has tokens for previous season reports
3. If both true → rollover tokens to new season

**The Problem:**

* Logic checked Salesforce for single report purchases (no direct database representation)
* Used proxy: "has base license + has previous season tokens = probably has single report"
* This was already fragile and not guaranteed accurate
* When base licenses were removed in September, this proxy broke completely

**Why Category-Wide Subscriptions Worked:**

Category-wide content subscriptions (e.g., AppDome) had different licensing structure:

* Still had appropriate access licenses after September restructure
* Passed validation successfully
* Tokens generated correctly on Dec 3 at midnight

**Impact on Processing:**

* **Expected:** \~270+ tokens auto-generated at midnight Dec 3
* **Actual:** 0 tokens generated for single report licenses
* **Category-wide:** All tokens generated successfully
* **Sidekiq:** 4 jobs failed with access license errors (different subset of issues)

---

## Impact

**Customer-Facing Impact:**

* 270+ customers received "Winter 2026 reports released" email notifications
* Customers navigated to MyG2 Report Library expecting accessible reports
* Found reports **locked/gated** instead of accessible
* Created disconnect between notification and actual access
* Customer confusion and potential support escalations
* Trust impact from promised access not being delivered


**Account Team Impact:**

* CSMs fielding customer questions about locked reports
* Manual workaround available but not scalable for 270+ customers
* Some CSMs already manually provisioning (e.g., Invoca at 9:06 AM Dec 3)
* Interrupted account team workflows on release day
* Required coordination to prevent duplicate manual provisioning

**Business Impact:**

* Winter 2026 content release disrupted
* Reduced customer satisfaction with content delivery
* Manual Data Ops intervention required (overnight/early morning work)
* Engineering resources diverted to incident response
* Potential revenue impact if customers perceive delivery failure

**What Worked Correctly:**

* Category-wide content subscriptions (full category licenses)
* Token generation system infrastructure (Sidekiq, scheduling)
* Manual token provisioning workaround
* Notification delivery system

---

## Resolution

### Immediate Mitigation

**Manual Provisioning by Data Ops Team:**

* Data Ops team manually created tokens for all 270+ affected customers
* Work completed overnight/early morning Dec 4 (by 5:53 AM)
* Used customer list provided by Jonathan Love (from Salesforce content customer report)
* Account teams instructed to avoid duplicate manual provisioning during fix


**Interim Workaround (Not Used at Scale):**

* Account teams _could_ manually provision tokens in Admin
* Some had already done so (e.g., Invoca)
* Decided not to use at scale due to:
    * Could complicate automated fix
    * Not scalable for 270+ customers
    * Risk of duplicate provisioning
    
**Investigation Tools:**

* Customer list: [Google Spreadsheet](https://docs.google.com/spreadsheets/d/1HgReVWQnpD-2nWFeCGC0AF4pCRld2Vbj9HDffTLtm5o/edit?gid=948198244#gid=948198244)
* Documentation: GATED_CONTENT_TOKEN_GENERATION.md created by AA-Ron
* Sidekiq analysis: Found 4 dead jobs with different error pattern

### Root Cause Details

**September 2025 Pricing Restructure:**

* Plans and pricing were restructured
* `AccessLicenses::Basic` licenses removed
* Replaced with Enterprise/Professional tiers
* Single report licensing model not properly adapted
* Token generation validation not updated

**Original PR (9 Months Ago - March 2025):**

* [ITS-261](https://g2crowd.atlassian.net/browse/ITS-261): Grid Reports not getting rolled over to next report seasons
* Goal: Auto-rollover tokens for single report purchases across seasons
* Implementation: Check for base license + previous season tokens
* Limitation: Proxy logic, not guaranteed accurate, fragile

**Current State:**

* No direct database component for "single report purchase"
* Must check Salesforce to determine single report purchases
* Token generation relies on access license validation
* Logic breaks when access license structure changes

---

## Contributing Factors

**Inadequate Change Impact Analysis:**

* September pricing restructure didn't evaluate impact on token generation
* Token generation validation logic not updated when Basic licenses removed
* No testing of token generation with new license structure
* Change implemented without considering downstream dependencies

**Fragile Logic Design:**

* Token generation used proxy logic (base license + previous tokens = single report)
* Already known to be "not accurate" according to Mohan's comments
* No direct database representation of single report purchases
* Dependency on Salesforce as source of truth

**Lack of Integration Testing:**

* No end-to-end test for token generation across season rollover
* No validation that September pricing changes worked with December token generation
* Test coverage didn't include single report license scenarios

**Monitoring Gaps:**

* No alerting on token generation failure rates
* No automated detection that 270+ expected tokens weren't created
* Manual discovery by account teams noticing locked reports
* No metrics tracking token generation success/failure by license type

**Documentation:**

* Token generation logic not well-documented
* Dependencies between pricing structure and token generation not explicit
* No architecture diagram showing license type → token generation flow

**Timing:**

* September restructure → December token generation (3-month gap)
* Issue dormant until Winter 2026 release day
* Previous seasons (Spring, Summer, Fall 2025) worked because Basic licenses still existed
* Time delay masked the problem

---

## Action Items

### Immediate (Completed)
* ✅ Identify affected customers (Jonathan Love - Completed Dec 3)
* ✅ Root cause analysis (AA-Ron, cheddar - Completed Dec 3)
* ✅ Manual token provisioning for all 270+ customers (Data Ops - Completed Dec 4)
* ✅ Document incident and findings (AA-Ron - Completed Dec 3)
* ✅ Verify manual provisioning complete (Jonathan Love - Completed Dec 4)

### Short-term (Q1 2026)
* **\\[INCOMPLETE\\]** ITS team to implement long-term fix for single report token generation (ITS - \\[ITS-xxx\\] - Q1 2026)
* **\\[INCOMPLETE\\]** Update token generation validation to work with Enterprise/Professional licenses (Engineering - Q1 2026)
* **\\[INCOMPLETE\\]** Add database component for single report purchases (eliminate Salesforce dependency) (Engineering - Q1 2026)
* **\\[INCOMPLETE\\]** Add alerting on token generation failures (SRE - \\[PE-xxx\\] - Q1 2026)
* **\\[INCOMPLETE\\]** Document token generation architecture and dependencies (Engineering - Q1 2026)

### Long-term (Q1-Q2 2026)
* **\\[INCOMPLETE\\]** Replace fragile proxy logic with direct single report license tracking (Platform - Q1 2026)
* **\\[INCOMPLETE\\]** Add integration tests for token generation across all license types (QA - Q1 2026)
* **\\[INCOMPLETE\\]** Implement change impact analysis process for pricing/licensing changes (Product/Engineering - Q1 2026)
* **\\[INCOMPLETE\\]** Add metrics dashboard for token generation by license type (SRE - Q1 2026)
* **\\[INCOMPLETE\\]** Create pre-release checklist for seasonal content releases (Operations - Q2 2026)
* **\\[INCOMPLETE\\]** Add synthetic monitoring for token generation pipeline (SRE - Q2 2026)

---

## Related Incidents

* [2025-12-03 RCA: Automod Not Approving or Rejecting Reviews](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5239242758) - Similar validation logic issue
* [2025-11-26 RCA: 500 Error on Teams Org Users Page](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5238095887) - Code change breaking existing functionality
* [2025-11-07 RCA: Reviews Showing No Text - Translation Job Backlog](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5146214434) - Sidekiq job processing issue

---

## Lessons Learned

**What Went Well:**

* Fast identification of root cause (\~2.5 hours from start to identification)
* Excellent collaboration between Jonathan Love, AA-Ron, and cheddar
* Data Ops team able to complete manual remediation overnight
* Good documentation created during incident (GATED_CONTENT_TOKEN_GENERATION.md)
* Effective communication to prevent duplicate manual provisioning
* Customer list quickly identified from Salesforce reports
* Mohan provided valuable historical context about fragile logic

**What Could Be Improved:**

* Pricing restructure should have included token generation impact analysis
* Need proactive testing of token generation before each season release
* Should have automated detection of missing token generation
* Fragile proxy logic should be replaced with direct license tracking
* Need integration tests covering all license types
* Earlier detection (should have been caught at midnight Dec 3, not afternoon)
* Better documentation of cross-system dependencies

**Key Insights:**

* **Delayed failure modes are dangerous:** September change broke December functionality
* **Fragile logic eventually breaks:** Proxy logic ("base license + previous tokens = single report") was known to be fragile and finally failed
* **Change impact analysis is critical:** Major pricing changes need comprehensive downstream analysis
* **Direct data > proxy logic:** Checking Salesforce instead of having database component creates fragility
* **Seasonal releases need pre-flight checks:** Token generation should be verified before each release
* **Silent failures need monitoring:** 270+ missing tokens should have triggered alerts

**Critical Questions for Follow-up:**

1. Are there other systems using similar fragile proxy logic based on Basic licenses?
2. What other downstream impacts did the September pricing restructure have?
3. Can we implement a pre-release token generation dry run for each season?
4. Why don't we have a direct database representation of single report purchases?
5. Are there still some missing tokens? (Jonathan's 10:40 AM question about additional products)

**Recommendations:**

* **Priority 1:** Implement ITS long-term fix before Spring 2026 release
* **Priority 2:** Add monitoring for token generation success rates immediately
* **Priority 3:** Document all dependencies on access license types across codebase
* **Priority 4:** Create change impact analysis checklist for pricing/licensing changes
* **Priority 5:** Establish pre-release testing protocol for seasonal content

---

**Incident:** [Rootly Incident](https://root.ly/iv2a9o)    
**Jira:** \\[SR-xxx\\] - (To be created/linked)    
**Related Jira:** [ITS-261](https://g2crowd.atlassian.net/browse/ITS-261) - Grid Reports not getting rolled over to next report seasons (Original implementation)    
**Customer List:** [Google Spreadsheet](https://docs.google.com/spreadsheets/d/1HgReVWQnpD-2nWFeCGC0AF4pCRld2Vbj9HDffTLtm5o/edit?gid=948198244#gid=948198244)    
**Slack Channel:** #911-standalone-report-licenses-not-getting-winter-2026-reports-auto-provisioned

**Author:** Aaron Henderson | **Date:** Dec 11, 2025 | **Incident:** Dec 3-4, 2025

---

## Appendix: Technical Details

### Sidekiq Dead Jobs

Found 4 dead `GenerateReportTokensJob` jobs in Sidekiq with access license validation errors. These appear to be a subset of the broader issue, possibly customers with additional licensing problems beyond the Basic license removal.

### Token Generation System Architecture

**Components:**

1. Sidekiq background job: `GenerateReportTokensJob`
2. Scheduled execution: \~12:00-12:01 AM Central on release day
3. Validation: Access license presence check
4. Data sources: G2 database + Salesforce (for single report identification)

**License Types (Pre-September 2025):**

* AccessLicenses::Basic (removed)
* Single report licenses
* Category-wide licenses

**License Types (Post-September 2025):**

* Enterprise licenses
* Professional licenses
* Single report licenses (unchanged)
* Category-wide licenses (unchanged)

### Previous Season Success

* **Spring 2025:** Tokens generated successfully
* **Summer 2025:** Tokens generated successfully
* **Fall 2025:** Tokens generated successfully
* **Winter 2026:** Failed for single report licenses

This confirms the September pricing restructure as the breaking change.