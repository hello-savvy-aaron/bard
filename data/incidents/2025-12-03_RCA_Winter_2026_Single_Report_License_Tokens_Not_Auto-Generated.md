# P1 RCA: Winter 2026 Single Report License Tokens Not Auto-Generated

## Executive Summary

On December 3, 2025, approximately 244-270 customers with single report licenses did not receive auto-generated tokens for Winter 2026 gated content, despite receiving notification emails that their reports were released. The issue was caused by a September 2025 pricing restructure that removed `AccessLicenses::Basic` licenses, breaking the validation logic in the token generation system. The validation required a Basic license to exist before generating tokens, but customers no longer had these licenses after the restructure. Resolution required manual token provisioning by the Data Ops team for all affected customers, completing early morning December 4. A long-term fix is needed from the ITS team to address the fragile licensing validation logic.

**Severity:** 911 (P1)    
**Resolution Time:** \~15 hours (2:55 PM Dec 3 → 5:53 AM Dec 4)    
**Services Impacted:** Gated Content Token Generation, MyG2 Report Library, Single Report Licenses    
**Customer Impact:** 244-270 customers unable to access Winter 2026 reports they purchased, despite receiving release notifications

---

## Timeline

### December 3, 2025

**14:55 (2:55 PM) CST** - Rootly created incident channel    
**14:55** - Jonathan Love marked incident as in triage    
**14:56** - AA-Ron acknowledged alert about standalone report licenses    
**14:57** - AA-Ron and jlove scheduled call for details    
**14:58** - AA-Ron notified that Nic (after hours) may need to be contacted    
**14:58** - jlove noted likely provisioning behavior, not pipeline issue    
**15:01 (3:01 PM)** - AA-Ron joined Zoom    
**15:04** - fbuzila joined channel    
**15:15** - jlove shared customer list: 270+ affected product licenses    
**15:31** - cheddar joined investigation    
**15:36** - AA-Ron shared detailed documentation: GATED_CONTENT_TOKEN_GENERATION.md    
**15:42** - **Root cause investigation begins:** Found 4 dead `GenerateReportTokens` jobs in Sidekiq    
**15:43** - Jobs complaining about access license validation failure    
**15:44** - jlove questioned if 1-2 cases breaking whole job    
**15:46** - AA-Ron identified 4 dead jobs might be unpaid/unrenewed licenses    
**15:46** - jlove asked about manual workaround (one-off provision in admin)    
**15:46** - AA-Ron approved manual workaround    
**15:49** - jlove took break to walk dog    
**15:52** - AA-Ron asked jlove to wait before telling teams to provision    
**15:56** - AA-Ron and cheddar working on fix, asked jlove to hold off    
**15:57** - jlove reverted message asking teams to hold off on manual provisioning    
**16:12 (4:12 PM)** - AA-Ron requested Zoom when jlove returns    
**16:24** - **Key finding:** Code requires base access license for single reports, most customers don't have it    
**16:25** - jlove questioned if new requirement from September/October pricing changes    
**16:26** - AA-Ron shared screenshot of PR    
**16:28** - **Historical context identified:** PR from 9 months ago by Mohan for automatic rollover    
**16:28** - Ticket reference: ITS-261 about grid reports rollover    
**16:30** - jlove noted functionality recently implemented but not working    
**16:30** - AA-Ron tapping Mohan for investigation    
**16:46** - AA-Ron asked how jlove produced customer list    
**17:00 (5:00 PM)** - jlove: Customer list from Salesforce content customer report    
**17:03** - **AA-Ron: Fix ready, root cause known** (thanks to cheddar)    
**17:38** - Mohan Thanigaivelan added to channel    
**17:48** - **Comprehensive incident summary posted** with root cause details    
**17:48** - Status changed to "Started"    
**17:48** - Status changed to "Mitigated"    
**23:38 (11:38 PM)** - AA-Ron noted 4 dead Sidekiq jobs failed for different reason

### December 4, 2025

**04:51 AM CST** - Mohan explained: No access license component for single reports in system    
**04:51** - Mohan: ITS team working on long-term solution, Data Ops will manually create tokens    
**05:45 AM** - jlove asked Mohan why previous quarters worked but not this one    
**05:53 AM** - **jlove confirmed: Data Ops completed manual provisioning** ✅    
**06:01 AM** - Mohan explained detailed logic:

* Logic checked for base license + previous season tokens → rollover
* Pricing plan upgrade removed base license (changed to Enterprise/Professional)
* Logic broke when access license structure changed
* ITS working on long-term fix  
  **06:10 AM** - jlove thanked for additional context    
  **10:10 AM** - Status changed to "Closed"    
  **10:40 AM** - jlove requested cheddar's product list for additional digging (still hearing one-off reports)

**Total Duration:** \~15 hours from detection to manual provisioning completion

---

## Root Cause

### Primary Cause: licensing Validation Logic Broken by September 2025 Pricing Restructure

The automatic token generation system for single report licenses contained validation logic that required customers to have an `AccessLicenses::Basic` license. In September 2025, G2's pricing and packaging were restructured, removing Basic licenses entirely and replacing them with Enterprise/Professional tiers. The token generation code was never updated to reflect this change, causing validation to fail for all single report license customers.

**Technical Details:**

**Token Generation Validation Code:**

```ruby
validate do
  next if access_licenses.size.positive?
  errors.add(:base, 'product does not have access to reports for this category')
end
```

**The Broken Logic Chain:**

1. **September 2025:** Pricing restructure removed `AccessLicenses::Basic`
2. **Previous seasons (Spring, Summer, Fall 2025):** Tokens generated before restructure, customers still had Basic licenses
3. **December 3, 2025 (Winter 2026 release):** Token generation attempted
4. **Validation check:** Does customer have `access_licenses`?
5. **Result:** No Basic license found → validation fails
6. **Outcome:** Token not generated, job silently fails (or errors for 4 cases)

**Historical Context - The Original Implementation (9 months ago):**

* **PR by Mohan Thanigaivelan** (March 2025): Automatic token rollover for seasonal reports
* **Goal:** If vendor purchased single report, auto-provision all seasonal versions during subscription
* **Approach:** Check if vendor has base license + previous season tokens → rollover to new season
* **Ticket:** [ITS-261](https://g2crowd.atlassian.net/browse/ITS-261) - Grid Reports not getting rolled over to next report seasons
* **Worked successfully:** Spring, Summer, Fall 2025 (before pricing restructure)

**Why It Broke:**

* Logic assumed presence of base access license as proxy for "has single report subscription"
* No direct component/license type in system for "single report license"
* Had to infer from Salesforce data + presence of base license
* When base license removed in September, inference chain broke
* No monitoring to detect generation failures
* Jobs failed silently (except 4 dead jobs in Sidekiq)

**The Fragile Architecture:**

Mohan's explanation (Dec 4, 6:01 AM):

> "Our logic was to check if vendor purchased base license and has tokens for previous season reports, we then rollover the tokens to the new season reports. This approach doesn't guarantee that they purchased the single report for sure. Based on the data available on our database, this is the closest way of finding if they purchased single report license or not. Again, this is not accurate though."

**Why Single Reports vs Category-Wide Worked Differently:**

* **Category-wide subscriptions (e.g., AppDome):** Worked correctly, tokens generated
* **Single report subscriptions (e.g., Impartner, Invoca):** Failed validation
* Different license structures and validation paths
* Category-wide doesn't rely on Basic license validation

---

## Impact

**Customer-Facing Impact:**

* **\~244-270 customers** with single report licenses affected
* Received "Winter reports released" email notifications
* Navigated to MyG2 Report Library
* Found reports **locked** instead of accessible
* Customers paid for access but couldn't view content
* Support tickets and escalations from account teams

**Specific Customer Examples:**

* Impartner
* Invoca (manually fixed by 9:06 AM by account team)
* AppDome (category-wide, worked correctly)
* 270+ products across \~244 customer accounts

**Business Impact:**

* Customer satisfaction impact on day of major release
* Account teams scrambling to understand issue
* Some teams manually provisioning tokens before understanding scope
* Support and CSM time spent on individual cases
* Data Ops team required for mass manual remediation
* Revenue risk from customers unable to access purchased content

**Operational Impact:**

* Multiple teams involved: Engineering, Data Ops, ITS, CSM/Account teams
* After-hours investigation (Nic potentially needed)
* Manual provisioning workaround created extra work
* 4 dead Sidekiq jobs requiring investigation

**Trust Impact:**

* Customers received notification of content they couldn't access
* Appears G2 systems aren't properly integrated
* "We sent you an email but the product doesn't work" scenario

---

## Resolution

### Investigation Phase (Dec 3, 2:55 PM - 5:03 PM)

**Key Investigation Steps:**

1. AA-Ron and jlove call to understand scope
2. Customer list identified: 270+ product licenses affected
3. AA-Ron created detailed documentation (GATED_CONTENT_TOKEN_GENERATION.md)
4. Found 4 dead `GenerateReportTokens` jobs in Sidekiq
5. Identified validation error about missing access licenses
6. Traced back to Mohan's PR from 9 months ago
7. Connected to September pricing restructure
8. cheddar helped identify fix approach

### Attempted Technical Fix (Dec 3, Evening)

**Script-Based Fix:**

* AA-Ron and cheddar developed script to generate tokens
* Script tested but didn't work properly
* Decision made to hand off to Data Ops for manual fix
* Too risky to run automated fix without full testing

### Manual Remediation (Dec 3 Evening - Dec 4 Morning)

**Data Ops Manual Fix:**

* Data Ops team manually created tokens for all affected customers
* Work completed overnight
* Confirmed complete by jlove at 5:53 AM Dec 4
* All 244-270 customers provisioned

**Interim Workaround:**

* Account teams could manually create tokens in Admin
* Some teams already doing this (e.g., Invoca at 9:06 AM)
* AA-Ron initially approved then asked teams to hold off
* Not scalable given volume of affected customers

### Long-Term Solution (Pending)

**ITS Team Investigation:**

* ITS team assigned to develop long-term fix
* Need to create proper license component for single report subscriptions
* Current approach too fragile (breaks when access license structure changes)
* No direct way to identify single report purchases in database
* Currently requires checking Salesforce to determine single report licenses

**Technical Debt Identified:**

* No database representation of "single report license" as distinct entity
* Inference logic using base license as proxy
* Validation tied to license type that no longer exists
* No monitoring for token generation failures

---

## Contributing Factors

**Architecture Issues:**

* No direct component/license type for single report subscriptions
* Token generation logic inferred from proxy signals (base license)
* Fragile validation tied to specific license structures
* System assumes licenses won't change structure
* No abstraction layer between pricing changes and provisioning logic

**Pricing Restructure (September 2025):**

* Removed `AccessLicenses::Basic` licenses
* Replaced with Enterprise/Professional tiers
* No impact analysis on downstream dependencies
* Token generation logic not updated
* Worked for 3 months before breaking (previous seasons generated before change)

**Testing Gaps:**

* No integration tests for seasonal token rollover
* No validation that token generation works without Basic license
* Pricing changes deployed without end-to-end testing
* No automated testing of token generation pipeline

**Monitoring Gaps:**

* No alerting on token generation failures
* 4 dead Sidekiq jobs not caught proactively
* Silent failures for 244+ customers
* Discovered via customer reports on release day
* No metrics on expected vs actual token generation count

**Communication Gaps:**

* Pricing team → Engineering handoff didn't include provisioning impact
* September changes didn't trigger review of dependent systems
* 3-month lag between change and impact (seasonal release cycle)
* No documentation of token generation dependencies

**Data Management:**

* Single report purchases only tracked in Salesforce
* No authoritative source in application database
* Requires manual inference from multiple signals
* Creates fragile integrations

---

## Action Items

### Immediate (Completed)

* ✅ Manual provisioning by Data Ops for all affected customers (Data Ops - Completed Dec 4, 5:53 AM)
* ✅ Root cause identification (AA-Ron, cheddar - Completed Dec 3)
* ✅ Customer list compilation (jlove - Completed Dec 3)
* ✅ Incident documentation (AA-Ron - Completed Dec 3)

### Short-term (Q4 2025 / Q1 2026)

* **\[INCOMPLETE\]** Create proper license component for single report subscriptions (ITS Team - Q1 2026)
* **\[INCOMPLETE\]** Update token generation validation logic to not depend on Basic license (Engineering - Q1 2026)
* **\[INCOMPLETE\]** Add monitoring and alerting for token generation failures (SRE - PE-xxx - Q4 2025)
* **\[INCOMPLETE\]** Document dependencies between pricing structure and provisioning (Platform - Q4 2025)
* **\[INCOMPLETE\]** Add integration tests for seasonal token rollover (QA - Q1 2026)
* **\[INCOMPLETE\]** Investigate remaining one-off cases mentioned by jlove (Engineering - Q4 2025)

### Long-term (Q1 2026)

* **\[INCOMPLETE\]** Create database representation of single report licenses (Platform - Q1 2026)
* **\[INCOMPLETE\]** Eliminate dependency on Salesforce for provisioning decisions (Platform - Q1 2026)
* **\[INCOMPLETE\]** Add abstraction layer between pricing changes and provisioning logic (Architecture - Q1 2026)
* **\[INCOMPLETE\]** Implement comprehensive monitoring for gated content access (SRE - Q1 2026)
* **\[INCOMPLETE\]** Create pricing change impact assessment checklist (Platform/Product - Q1 2026)
* **\[INCOMPLETE\]** Add daily reconciliation job comparing expected vs actual tokens (Engineering - Q1 2026)

---

## Related Incidents

* [2025-12-03 RCA: Automod Not Approving or Rejecting Reviews](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5239242758) - Similar validation logic issue
* [2025-11-26 RCA: 500 Error on Teams Org Users Page](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5238095887) - Code change breaking existing functionality

---

## Lessons Learned

**What Went Well:**

* Fast escalation and investigation (AA-Ron, jlove, cheddar)
* Good collaboration between Engineering and Product teams
* Historical context quickly identified (Mohan's PR)
* Data Ops team available for manual remediation
* Incident documented in detail for future reference
* Clear communication about holding off on workarounds
* Root cause fully understood before closing

**What Could Be Improved:**

* Pricing restructure should have included provisioning impact analysis
* Token generation logic too fragile (breaks with pricing changes)
* No monitoring to catch failures proactively
* Silent failures masked the problem
* Should have direct database representation of single report licenses
* Need integration tests for seasonal content releases
* Validation logic should be resilient to license structure changes

**Key Insights:**

* **Temporal disconnect:** Change in September → Break in December (seasonal cycle)
* **Proxy signals are fragile:** Using base license as proxy for single report purchase
* **Pricing ≠ isolated change:** Pricing restructure has downstream provisioning impacts
* **Silent failures are dangerous:** 244 customers affected without alerts
* **Salesforce as source of truth:** Creates integration brittleness
* **Seasonal testing:** Need to test full seasonal rollover cycle

**Critical Questions:**

* Why doesn't the database have a concept of "single report license"?
* Why is Salesforce the authoritative source for provisioning decisions?
* What other systems depend on the old license structure?
* Why did 4 Sidekiq jobs fail loudly while 244 failed silently?
* Are there other seasonal processes with similar fragility?

**Pattern Recognition:**

This incident follows a common pattern:

1. System designed with assumptions about data structure
2. Data structure changes months later for valid business reasons
3. Downstream systems break because assumptions no longer hold
4. Break happens on scheduled event (seasonal release)
5. Discovered via customer impact, not monitoring

**Better approach:**

1. Abstract provisioning logic from license structure
2. Create explicit database entities for all license types
3. Test changes against full seasonal cycle
4. Monitor expected vs actual provisioning
5. Document and test cross-system dependencies

**Recommendations:**

* **Priority 1:** Add monitoring for token generation failures immediately
* **Priority 2:** Create proper license component for single reports (ITS team already assigned)
* **Priority 3:** Implement daily reconciliation comparing expected vs actual tokens
* **Priority 4:** Document all provisioning dependencies on license structure
* **Priority 5:** Create pricing change impact assessment checklist

---

## Additional Context

### The Seasonal Content Release Process

**Tokens should auto-generate at \~12:00-12:01 AM Central on release day**

* Spring 2025: ✅ Generated successfully
* Summer 2025: ✅ Generated successfully
* Fall 2025: ✅ Generated successfully
* **Winter 2026 (Dec 3, 2025): ❌ Failed** (this incident)

**Why Previous Seasons Worked:**

* Pricing restructure happened in September 2025
* Fall 2025 reports released before restructure impact
* Winter 2026 was first release after restructure
* Customers still had Basic licenses for previous seasons
* Tokens generated before Basic licenses removed

### Dead Sidekiq Jobs Investigation

**4 dead** `GenerateReportTokens` jobs found:

* These failed with explicit errors (access license validation)
* Separate from the 244 silent failures
* May represent customers who didn't renew or pay
* Different failure mode than bulk silent failure
* Requires separate investigation

### Data Ops Manual Process

* Used admin interface to provision tokens
* One-off process for each affected customer
* Completed overnight by team
* Not sustainable long-term
* Validates that manual provisioning is possible (important for workaround)

---

**Incident:** [Rootly Incident](https://root.ly/iv2a9o)    
**Jira:** ITS-261 (original ticket), ITS-xxx (long-term fix - to be created)    
**Slack Channel:** #911-standalone-report-licenses-not-getting-winter-2026-reports-auto-provisioned    
**Customer List:** [Google Spreadsheet](https://docs.google.com/spreadsheets/d/1HgReVWQnpD-2nWFeCGC0AF4pCRld2Vbj9HDffTLtm5o/edit?gid=948198244#gid=948198244) (270+ affected products)    
**Historical PR:** Mohan's token rollover implementation (9 months prior)

**Affected Customers (Sample):**

* Impartner
* Invoca
* \~244-270 total customers with single report licenses

**Author:** Aaron Henderson | **Date:** Dec 11, 2025 | **Incident:** Dec 3-4, 2025
