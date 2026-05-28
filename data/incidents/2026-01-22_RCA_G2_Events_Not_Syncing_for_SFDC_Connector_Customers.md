## RCA: G2 Events Not Syncing for All SFDC Connector Customers

### Executive Summary

Starting January 22, 2026, G2 Events stopped syncing to Salesforce for all SFDC Connector customers. The root cause was a Salesforce Bulk API version upgrade from v38 to v58 (and RESTforce 58) deployed on January 22nd to fix a separate issue with G2 Visiting Organizations. While the upgrade fixed the visiting org sync, it introduced a side effect that moved all new G2 Events to an "unsynced" AASM status due to Salesforce version compatibility issues. The fix was deployed by Raghavendra Reddy K, and the incident was formally closed on February 4, 2026.

**Severity:** Sev-0 (per PSI-2384)    
**Resolution Time:** \~5 days 12 hours (Jan 29 10:32 AM → Feb 3 11:09 PM MST)    
**Time from Break to Detection:** \~7 days (Jan 22 → Jan 29)    
**Services Impacted:** SFDC Connector — G2 Events sync for all customers    
**Rootly:** Incident #56 | Jira: SR-224, PSI-2384    
**Reported by:** Nikita Washington    
**Slack Channel:** #911-g2-events-are-not-syncing-for-all-sfdc-connector-customers

### Timeline

* **Jan 22, 2026** — Salesforce Bulk API version upgraded from v38 to v58, RESTforce updated to v58 (to fix separate visiting org sync issue)
* **Jan 22, 2026** — Side effect: all new G2 Events begin failing to sync, moved to "unsynced" AASM status
* **Jan 29, 10:32 AM MST** — Nikita Washington creates incident via Rootly after multiple customer reports
* **Jan 29, 10:34 AM MST** — Aaron Henderson acknowledges alert, assigned as Commander
* **Jan 29, 11:25 AM CST** — PSI-2384 created with detailed investigation (Backblaze as primary reporter, $60K ACV)
* **Jan 30, 4:20 AM CST** — Raghavendra Reddy K posts root cause analysis: Salesforce Bulk API upgrade caused compatibility issues with G2 Events sync
* **Jan 30** — Fix deployed; events begin syncing again. \~8K records in "sync_failed" status (expected — customer-side data cleanup)
* **Feb 3, 11:09 PM MST** — Aaron Henderson formally closes Rootly incident and archives Slack channel

### Root Cause

On January 22, 2026, the Salesforce Bulk API version was upgraded from v38 to v58 (along with RESTforce 58) to fix an issue where G2 Visiting Organizations were not syncing properly due to the old API version. While this upgrade resolved the visiting org sync issue, it introduced a **side effect in the G2 Events sync pipeline**. The version change caused Salesforce version compatibility issues that prevented G2 Events from being created/synced, moving them all to an "unsynced" AASM state.

### Impact

* **All SFDC Connector customers** stopped receiving G2 Event data in Salesforce starting Jan 22
* Multiple customers reported the issue (Backblaze, and others confirmed via Metabase query)
* Buyer Intent notification workflows dependent on G2 Events were disrupted
* Internal G2 Salesforce configuration also affected
* \~7 day detection gap before the issue was reported

### Resolution

Raghavendra Reddy K identified the root cause (Salesforce API version compatibility) and deployed a fix. After the fix, events began syncing again. Approximately 8,000 records remained in "sync_failed" status — this was identified as expected behavior due to customer-side data cleanup (e.g., deleted visiting organization records).

A separate Backblaze-specific issue was identified where their Salesforce Flow triggered on the G2 Events object was causing UNKNOWN_EXCEPTION errors — this was customer-specific and not related to the platform-wide issue.

### Action Items

- [ ] Implement integration testing for Salesforce API version upgrades covering all sync types (Events, Visiting Orgs, etc.) before deployment (Engineering)
- [ ] Add monitoring/alerting for G2 Events sync failure rates across all customers (SRE)
- [ ] Reduce detection time — add automated alerting when "unsynced" AASM state exceeds threshold (Engineering)
- [ ] Create runbook for Salesforce API version upgrade procedures (Engineering)

---

**Author:** Aaron Henderson | **Date:** Feb 11, 2026 | **Incident:** Jan 22-Feb 3, 2026