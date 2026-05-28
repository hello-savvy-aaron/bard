# P1 RCA: Automod Not Approving or Rejecting Reviews

## Executive Summary

From December 3-4, 2025, the Automod system failed to properly process review approvals, creating a significant backlog for the Trust & Safety team. Automod was processing only 25-50 reviews per day compared to the baseline of 500-1000 reviews, representing a 90-95% reduction in throughput. The issue was caused by code that incorrectly ignored reviews with empty `rejection_reason` fields in the CSV file—these were legitimate approvals, not errors. Resolution required a code fix to allow nil values for `rejection_reason`, deployed approximately 20 hours after detection.

**Severity:** 911 (P1)    
**Resolution Time:** \~20 hours from detection to resolution    
**Services Impacted:** Automod Review Processing, Trust & Safety Operations    
**Customer Impact:** Week-long backlog of reviews awaiting moderation, reduced review publishing velocity

---

## Timeline

**Dec 3, 14:17 CST (2:17 PM)** - Rootly created incident channel    
**14:17** - Alert acknowledged by AA-Ron    
**14:17** - dbae joined channel    
**14:19** - AA-Ron confirmed outage, prepared to start incident    
**14:21** - fbuzila joined channel    
**14:24** - jsteinauer confirmed: Automod processing 25-50 reviews/day vs baseline 500-1000    
**14:24** - nakhter investigating from Data Science team    
**14:33** - Status changed to "Started"    
**15:27** - owen, Prashant, and nakhter joined investigation    
**20:45** - nakhter questioned if changes were made to CSV pickup pipeline from S3    
**20:45** - Ajeet, Vatsal, and bchakraborty added to channel    
**23:46** - **Root cause identified:** Reviews without rejection_reason (approvals) being ignored due to empty rejection_reason in CSV    
**23:46** - Ajeet assigned to implement fix

**Dec 4, 00:50 CST (12:50 AM)** - PR #36090 submitted by Ajeet    
**01:02** - PR approved by deepan-g2    
**01:16** - PR merged by ajeet-g2    
**03:03** - Ajeet verified fix status with nakhter    
**03:28** - nakhter confirmed issue resolved    
**03:30** - Thanks to all teams for collaboration    
**07:08** - jsteinauer inquired about backlog cleanup    
**07:10** - nakhter confirmed past week reviews handled by manual moderation or picked up in second run    
**10:09** - Incident status changed to "Closed"

**Total Duration:** \~20 hours from detection to resolution (including overnight investigation/fix)

---

## Root Cause

### Primary Cause: CSV Processing Logic Error

The UE (Unified Experience) code that processes Automod CSV files from S3 was incorrectly rejecting reviews with empty `rejection_reason` fields. These empty fields represented **approved reviews**, not data errors, but the code treated them as invalid entries and ignored them entirely.

**Technical Details:**

* Automod Data Science pipeline generates CSV files with moderation decisions
* CSV includes: review data + decision (approve/reject) + rejection_reason (if rejected)
* **Approved reviews:** Have decision="approve" with empty/nil `rejection_reason`
* **Rejected reviews:** Have decision="reject" with populated `rejection_reason`

**The Bug:**

* UE code expected all reviews in CSV to have a `rejection_reason` value
* Code validated presence of `rejection_reason` before processing
* Reviews with empty `rejection_reason` were silently dropped
* Only rejections (which have reasons) were being processed
* Approvals (which don't need reasons) were completely ignored

**Impact on Processing:**

* Baseline: 500-1000 reviews processed/day (mix of approvals and rejections)
* During incident: 25-50 reviews processed/day (rejections only)
* Reduction: 90-95% drop in throughput
* Approvals represented \~95% of normal Automod volume

**Why It Started:**

* Likely introduced by a recent code change that added validation for `rejection_reason`
* Change may have been intended to ensure rejected reviews had reasons
* Unintended consequence: blocked all approvals
* No test coverage for approval flow without rejection reasons

---

## Impact

**Trust & Safety Team:**

* Week-long backlog of unprocessed reviews
* Manual moderation workload increased dramatically
* Team had to manually process reviews Automod should have auto-approved
* Operational efficiency severely degraded
* Resource reallocation required to handle backlog

**Review Publishing Velocity:**

* Reviews stuck in moderation queue instead of being published
* Delayed time-to-publish for legitimate reviews
* Reduced content freshness on [G2.com](http://G2.com)
* Potential impact on vendor profile completeness

**Business Impact:**

* Trust & Safety team operating at reduced efficiency for a week
* Manual moderation costs increased
* Review publishing SLA potentially missed
* Vendor satisfaction risk from delayed review publication
* Reduced [G2.com](http://G2.com) content velocity

**Data Science Pipeline:**

* Automod model producing decisions correctly
* CSV files being generated properly
* Issue was entirely in UE consumption of those files

---

## Resolution

### Immediate Mitigation

**Code Fix by Ajeet (PR #36090):**

* Modified CSV processing logic to allow nil/empty `rejection_reason`
* Added logic to handle approvals (no rejection reason) separately from rejections
* Validation now distinguishes between:
    * Approved reviews (decision=approve, rejection_reason=nil) → Valid
    * Rejected reviews (decision=reject, rejection_reason=nil) → Invalid
    * Rejected reviews (decision=reject, rejection_reason=populated) → Valid
    
**Code Logic (Conceptual):**

```ruby
# Before (buggy):
def process_review(csv_row)
  return if csv_row[:rejection_reason].blank?  # Bug: Ignored approvals
  # Process review...
end

# After (fixed):
def process_review(csv_row)
  if csv_row[:decision] == 'reject'
    return if csv_row[:rejection_reason].blank?  # Rejections need reasons
  end
  # Process review... (allows approvals with nil rejection_reason)
end
```

**Deployment:**

* PR created at 12:50 AM
* Code review and approval by deepan-g2 at 1:02 AM
* Merged to production at 1:16 AM
* Monitoring began for subsequent Automod runs
* Verified working at 3:28 AM

### Backlog Cleanup

**Past Week Reviews:**

* Most reviews already handled by manual moderation during the outage
* Remaining reviews picked up in second Automod run after fix
* No permanent data loss
* All reviews eventually processed (manually or automatically)

**Automod Recovery:**

* System returned to baseline 500-1000 reviews/day processing
* Approval flow restored to normal operation
* Trust & Safety backlog cleared through combination of manual work and automatic processing

---

## Contributing Factors

**Testing Gaps:**

* No test coverage for approval flow (reviews without rejection reasons)
* Integration tests didn't validate both approval and rejection paths
* CSV processing validation was too strict without considering business logic
* Code change that introduced validation didn't account for approvals

**Monitoring:**

* No alerting on Automod throughput drop
* Issue discovered manually by Trust & Safety team noticing backlog
* No automatic detection of 90-95% processing reduction
* Metrics existed but no thresholds/alerts configured

**Validation Logic:**

* Overly strict validation treated missing rejection_reason as error
* Didn't distinguish between business logic (approvals don't need reasons) and data errors
* Assumed all valid reviews must have rejection_reason populated

**Communication Delay:**

* Issue may have started \~1 week before incident was filed
* Trust & Safety team manually processing backlog before escalating
* Delay in alerting engineering teams about processing degradation

**Documentation:**

* CSV schema documentation may not have clearly specified that rejection_reason is optional for approvals
* Data contract between Data Science and UE not fully explicit about field optionality

---

## Action Items

### Immediate (Completed)

* ✅ Identify root cause of CSV processing failure (nakhter, Data Science - Completed Dec 3)
* ✅ Code fix to allow nil rejection_reason for approvals (Ajeet - Completed Dec 4)
* ✅ PR #36090 review and merge (deepan-g2, Ajeet - Completed Dec 4)
* ✅ Verify fix and monitor Automod runs (nakhter - Completed Dec 4)
* ✅ Confirm backlog cleanup (nakhter, jsteinauer - Completed Dec 4)

### Short-term (Q4 2025)

* **\[INCOMPLETE\]** Add test coverage for approval flow (empty rejection_reason) (Engineering - Q4 2025)
* **\[INCOMPLETE\]** Add test coverage for rejection flow (populated rejection_reason) (Engineering - Q4 2025)
* **\[INCOMPLETE\]** Document CSV schema with field optionality rules (Data Science/Engineering - Q4 2025)
* **\[INCOMPLETE\]** Add alerting on Automod throughput drop >50% (SRE - \[PE-xxx\] - Q4 2025)
* **\[INCOMPLETE\]** Add metrics dashboard for Automod processing volume (SRE - Q4 2025)

### Long-term (Q1 2026)

* **\[INCOMPLETE\]** Implement data contract validation between DS and UE (Platform - Q1 2026)
* **\[INCOMPLETE\]** Add integration tests for full Automod pipeline (QA/Engineering - Q1 2026)
* **\[INCOMPLETE\]** Review all CSV processing logic for similar validation bugs (Engineering - Q1 2026)
* **\[INCOMPLETE\]** Establish SLA for Trust & Safety escalation to Engineering (Operations - Q1 2026)
* **\[INCOMPLETE\]** Add synthetic monitoring for Automod end-to-end flow (SRE - Q1 2026)

---

## Related Incidents

* [2025-11-26 RCA: 500 Error on Teams Org Users Page](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5238095887) - Similar code validation issue
* [2025-11-07 RCA: Reviews Showing No Text - Translation Job Backlog](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5146214434) - Different review processing issue

---

## Lessons Learned

**What Went Well:**

* Cross-team collaboration between Data Science, Engineering, and Trust & Safety
* Quick root cause identification once engineering was engaged (\~9 hours investigation)
* Fast code fix turnaround (\~1 hour from identification to merge)
* Comprehensive verification before closing incident
* Manual moderation prevented review backlog from becoming permanent issue
* Good communication in dedicated Slack channel
* Backlog cleanup handled automatically after fix

**What Could Be Improved:**

* Need proactive monitoring and alerting on Automod throughput
* Test coverage should include both approval and rejection paths
* Earlier escalation from Trust & Safety to Engineering (waited \~1 week)
* Better documentation of data contracts between systems
* More explicit validation logic that considers business rules
* Should have caught this in code review when validation was added

**Key Insights:**

* **Silent failures are dangerous:** System was failing for a week with no alerts
* **Test both happy and unhappy paths:** We tested rejections but not approvals
* **Validation needs business context:** Strict validation without understanding the business logic caused the bug
* **Data contracts matter:** Clear documentation of field optionality prevents assumptions
* **Monitoring is critical:** 90-95% throughput drop should have triggered automatic alerts

**Critical Question:**

* When was the buggy validation code introduced?
* Was this a recent change or has it been broken longer?
* Review git history to understand timeline of introduction

**Recommendations:**

* **Priority 1:** Add Automod throughput monitoring/alerting immediately
* **Priority 2:** Add comprehensive test coverage for Automod CSV processing
* **Priority 3:** Establish clear escalation path from Trust & Safety to Engineering
* **Priority 4:** Document all data contracts between Data Science and Engineering systems

---

**Incident:** [Rootly Incident](https://root.ly/q8wek0)    
**Jira:** [SR-217](https://g2crowd.atlassian.net/browse/SR-217) - Automod is not approving or rejecting reviews    
**GitHub PR:** [#36090](https://github.com/g2crowd/ue/pull/36090) - fix: Allow nil for rejection reason in automod\[SR-217\]    
**Slack Channel:** #911-automod-is-not-approving-or-rejecting-reviews

**Author:** Aaron Henderson | **Date:** Dec 11, 2025 | **Incident:** Dec 3-4, 2025