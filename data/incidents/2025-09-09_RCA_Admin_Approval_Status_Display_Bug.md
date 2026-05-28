# P2 RCA: Admin Approval Status Display Bug - Reviews Showing Rejected

## Executive Summary

On September 9, 2025, G2's admin approval system displayed reviews as "Rejected" when they were actually in "Pending Moderation" status. This cosmetic bug caused vendor confusion and escalations.

**Time to Resolution:** ~5 hours    
**Severity:** P2 (vendor-facing, trust impact)

## Timeline

**Sep 9, ~12:00 CST** - Issue reported (Jason Kerstiens escalating vendor concern)    
**16:49 CST** - Jason requests updates for vendor    
**16:51 CST** - Allan Sun identifies root cause: Automatic flagging logic showing rejection text    
**17:07 CST** - Allan confirms: "Only cosmetic, reviews aren't actually rejected"    
**17:17 CST** - Fix deployed    
**18:12 CST** - Resolution confirmed

## Root Cause

Backend automatic flagging logic was displaying rejection reasons for pending reviews. The reviews were correctly in "Pending Moderation" queue but UI incorrectly showed "Rejected" status.

**Technical Issue:** Automatic rejection text appearing before actual moderation decision made.

## Impact

* Vendor confusion and trust erosion
* CSM escalations
* Reviews were processing correctly, only display issue
* Vendor saw legitimate reviews marked "rejected"

## Resolution

Allan Sun fixed logic to only show rejection text when reviews actually rejected (not during automatic flagging).

## Lessons Learned

1. UI status must accurately reflect backend state
2. Cosmetic bugs can damage vendor trust
3. Automatic flagging systems need clear UI distinction from actual rejection

## Action Items

[ac:task-list](#)  
[ac:task](#)  
[ac:task-id](#)1</ac:task-id>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)Review all approval status display logic (Engineering - Q4 2025)</ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)2</ac:task-id>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)Add automated tests for approval status accuracy (QA - Q1 2026)</ac:task-body>  
</ac:task>  
</ac:task-list>

---

**Author:** Aaron Henderson | **Date:** Nov 5, 2025 | **Incident:** Sep 9, 2025    
**Resolver:** Allan Sun