## RCA: myG2 Admin Pages Crashing for Buyer Intent Customers

### Executive Summary

On January 19, 2026, myG2 admin pages for Buyer Intent customers began crashing. Gaurav Bhatt reported the issue via Rootly. Deepan Kumar was paged, identified the root cause, submitted a fix PR (g2crowd/ue #36719), and deployed the fix. The issue was confirmed resolved on January 20, 2026.

**Severity:** Not formally set    
**Resolution Time:** \~1 day 4 hours (Jan 19 5:54 AM → Jan 20 10:47 AM MST)    
**Services Impacted:** myG2 Admin — Buyer Intent customer profile pages    
**Rootly:** Incident #54 | Jira: SR-222    
**GitHub PR:** [#36719](https://github.com/g2crowd/ue/pull/36719)

### Timeline

* **Jan 19, 5:54 AM MST** — Gaurav Bhatt creates incident via Rootly
* **Jan 19, 5:55 AM MST** — Deepan Kumar paged via SRE Primary, acknowledges via mobile
* **Jan 19, 6:02 AM MST** — Deepan Kumar asks for more details and example URLs
* **Jan 19, 6:19 AM MST** — Incident marked as started
* **Jan 19, 6:21 AM MST** — Deepan Kumar posts: "Found the issue. Fix PR - [https://github.com/g2crowd/ue/pull/36719"](https://github.com/g2crowd/ue/pull/36719")
* **Jan 19, 6:45 AM MST** — Deepan Kumar confirms: "Deployed the fix and checked the same from my end. Looking good"
* **Jan 19** — Also related: separate incident created for My.G2 Whoopsiedoodles (#911-my-g2-whoopsiedoodles) — CSMs unable to switch and view profiles
* **Jan 20, 10:47 AM MST** — Aaron Henderson formally closes incident with note: "code fix"

### Root Cause

Code defect causing myG2 admin pages to crash when loading Buyer Intent customer profiles. Specific root cause identified and fixed by Deepan Kumar in PR #36719.

### Impact

* myG2 admin pages for Buyer Intent customers returning errors/crashing
* CSMs unable to view or switch between customer profiles
* Customer-facing impact: admin workflows blocked

### Resolution

Deepan Kumar identified the issue, submitted fix PR #36719, and deployed the fix. Confirmed working after deployment.

### Action Items

- [ ] Add monitoring for myG2 admin page error rates by customer type (SRE)
- [ ] Review similar code paths for other customer segments to prevent recurrence (Engineering)

---

**Author:** Aaron Henderson | **Date:** Feb 11, 2026 | **Incident:** Jan 19, 2026
