# P2→P3 RCA: Reviews Showing No Text - Translation Job Backlog

## Executive Summary

On November 7, 2025, recently submitted reviews across [G2.com](http://G2.com) displayed no text on public-facing profile pages. The issue was caused by Sidekiq translation jobs falling behind in their processing queue, leaving reviews without translated titles for display. The incident affected reviews created in the past 1-2 days (less than 1% of total reviews) and was downgraded from SEV-0 to SEV-1 due to limited scope. Mitigated in \~1 hour with a code fix to fallback to original language titles.

**Severity:** P2 → P3 (downgraded during incident)    
**Resolution Time:** \~1 hour for mitigation    
**Services Impacted:** [G2.com](http://G2.com) (review display)    
**Customer Impact:** Recent reviews (past 1-2 days) showing no text, <1% of total reviews affected

---

## Timeline

**Nov 7, 17:07 UTC (12:07 PM EST)** - Incident created by Gina Denenberg    
**17:07 UTC** - Slack channel created, services tagged ([G2.com](http://G2.com))    
**17:07 UTC** - Gina, Zoom meeting created    
**17:07 UTC** - Alert triggered to Aaron Henderson via phone/email/push/text    
**17:08 UTC** - Jira issue SR-210 created automatically    
**17:08 UTC** - Aaron Henderson acknowledged alert    
**17:08 UTC** - Aaron Henderson assigned as Commander    
**17:12 UTC** - Incident marked as started, investigation begins    
**17:11 UTC** - Flavius joined channel    
**18:10 UTC** - John joined channel to implement fix    
**18:12 UTC (1:12 PM EST)** - Incident mitigated and resolved    
**18:55 UTC** - Incident downgraded to SEV-1, summary updated    
**18:53 UTC** - Alex joined for post-incident verification    
**Nov 8, 18:12 UTC** - Incident Slack channel archived

**Total Duration:** \~1 hour 5 minutes to mitigation

---

## Root Cause

### Primary Cause: Sidekiq Translation Job Backlog

The Sidekiq background job queue responsible for translating review content fell behind in processing, creating a backlog of untranslated reviews. When new reviews were submitted, they were stored in the database but their `translated_title` field remained `nil` because the translation job had not yet executed.

**Technical Details:**

* Sidekiq worker processing reviews slower than submission rate
* Translation jobs queued but not executing in timely manner
* Reviews created in past 1-2 days had no `translated_title` value
* Frontend code attempted to display `translated_title` which was nil, resulting in blank text display
* Original review content existed in the database but in the original language (not translated)

**Why Translation Jobs Fell Behind:**

* Possible resource constraints (insufficient Sidekiq workers)
* Potential spike in review volume overwhelming translation capacity
* Possible translation API rate limiting or performance issues
* Sidekiq queue depth exceeded processing capacity

---

## Impact

**Customer-Facing:**

* Recent reviews (past 1-2 days) displayed with no visible text on profile pages
* Affected both vendor profile pages and product pages
* Users saw review cards with ratings but blank text content
* Impacted user trust and review credibility

**Business Impact:**

* Reduced value of recently submitted reviews
* Potential confusion for vendors seeing blank reviews
* Minor SEO impact for pages with affected reviews
* Limited scope: <1% of total reviews affected (only most recent submissions)

**Why Downgraded to SEV-1:**

* Narrow scope - only affected most recent reviews (<1% of total)
* Older reviews (vast majority) continued to display correctly
* Not a complete outage, partial functionality degradation
* Workaround available (fallback to original language)

---

## Resolution

### Immediate Mitigation (Tactical Fix)

**Code Change by John:**

* Modified review title display logic to include fallback mechanism
* If `translated_title` is nil/empty, display the original title in the original language
* Prevents blank text display while translation jobs catch up
* Fix deployed to production and confirmed working

**Code Logic:**
```ruby
# Pseudocode for the fix
def display_title
  translated_title.presence || original_title
  # Falls back to original language if translation not available
end
```

**Deployment:**

* Fix coded and reviewed
* Deployed to production \~1 hour after incident start
* Verified reviews now showing text (in original language if not translated)

### Strategic Fixes (Identified but Deferred)

The following long-term solutions require deeper analysis and business input:

1. **Investigate Sidekiq Queue Backlog:**

    * Determine why translation jobs are backing up
    * Identify bottlenecks in translation processing
    * Review Sidekiq worker configuration and scaling
    
2. **Add More Processing Resources:**

    * Scale Sidekiq workers to handle translation load
    * Increase concurrency for translation job processing
    * Consider dedicated translation worker pools
    
3. **Improve Translation Job Priority:**

    * Prioritize recent review translations
    * Implement queue prioritization for customer-facing content
    
4. **Alternative Display Strategy:**

    * Exclude untranslated reviews from public display temporarily
    * Show "translation in progress" indicator
    * Queue reviews for display only after translation complete
    
5. **Add Monitoring and Alerting:**

    * Alert when Sidekiq translation queue depth exceeds threshold
    * Monitor translation job processing lag
    * Track time-to-translation metrics
    
---

## Contributing Factors

**Sidekiq Resource Constraints:**

* Translation job queue processing slower than submission rate
* Insufficient worker capacity to handle current review volume
* No automatic scaling for translation workload

**Lack of Fallback Logic:**

* Frontend code assumed `translated_title` would always be populated
* No graceful degradation when translations pending
* Hard dependency on translation completion before display

**Monitoring Gaps:**

* No alerting on Sidekiq translation job backlog
* Translation processing lag not tracked as a metric
* Issue discovered via user report, not proactive monitoring

**Deployment Timing:**

* Unknown if recent code or configuration changes affected translation throughput
* Possible correlation with increased review volume or translation complexity

---

## Action Items

### Immediate (Completed)

* ✅ Implement fallback to original language titles (John - Completed Nov 7)

### Short-term (Q4 2025)

* **\[INCOMPLETE\]** Add Sidekiq monitoring for translation job backlog (Aaron - [PE-436](https://g2crowd.atlassian.net/browse/PE-436))
* **\[INCOMPLETE\]** Alert when translation queue depth exceeds threshold (Aaron - [PE-436](https://g2crowd.atlassian.net/browse/PE-436))
* **\[INCOMPLETE\]** Investigate root cause of Sidekiq translation backup (Engineering - Q4 2025)
* **\[INCOMPLETE\]** Document translation SLA expectations (Product/Engineering - Q4 2025)

### Long-term (Q1 2026)

* **\[INCOMPLETE\]** Scale Sidekiq workers for translation workload (Platform - Q1 2026)
* **\[INCOMPLETE\]** Implement translation queue prioritization (Engineering - Q1 2026)
* **\[INCOMPLETE\]** Add "translation in progress" UI indicators for pending reviews (Product - Q1 2026)
* **\[INCOMPLETE\]** Review and optimize translation job processing efficiency (Engineering - Q1 2026)

---

## Related Incidents

* [2025-10-01 RCA: Nextiva Reviews Text Missing](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5116297223) - Different translation logic edge case
* [2025-11-07 RCA: Review Links 500 Error](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5143396426) - Same day, different issue
* [2025-11-07 RCA: Report Pages 500 Error](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5145821208) - Same day, different issue

---

## Lessons Learned

**What Went Well:**

* Fast incident response and mitigation (\~1 hour)
* Proper severity assessment and downgrade when scope understood
* Good fallback solution that maintains functionality
* Clear communication with support team after downgrade
* Identified multiple potential long-term solutions

**What Could Be Improved:**

* Should have proactive monitoring for translation job backlog
* Fallback logic should have been in place from the start
* Need better visibility into Sidekiq queue health
* Translation processing capacity should scale with review volume

**Key Insight:**

* This incident reveals a systemic issue with translation job processing that has likely been building over time
* The backlog suggests either:

    * Review submission volume has increased beyond translation capacity
    * Translation service performance has degraded
    * Sidekiq worker configuration needs adjustment
    
* Without addressing the root cause, this issue may recur

**Recommendation:**

* Prioritize [PE-436](https://g2crowd.atlassian.net/browse/PE-436) (Sidekiq translation monitoring) to prevent recurrence
* Investigate translation job backlog as a strategic priority
* Consider this a warning sign of scaling issues with current translation infrastructure

---

**Incident:** [Rootly Incident-42](https://rootly.com/account/incidents/42-review-showing-no-text-on-public-facing-profile)    
**Jira:** [SR-210](https://g2crowd.atlassian.net/browse/SR-210)    
**Related Jira:** [PE-436](https://g2crowd.atlassian.net/browse/PE-436) - Add Alert for Sidekiq Translation Job Backlog    
**Slack Discussion:** [#sev1-bug-hub thread](https://g2dotcom.slack.com/archives/C08DDMLAJ9H/p1762541605000589)

**Author:** Aaron Henderson | **Date:** Nov 13, 2025 | **Incident:** Nov 7, 2025
