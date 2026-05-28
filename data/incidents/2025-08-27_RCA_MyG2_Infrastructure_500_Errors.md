# P2 RCA: MyG2 Infrastructure 500 Errors - Multiple Page Failures

## Executive Summary

On August 27, 2025, MyG2 experienced widespread 500 errors affecting Admin Users, Market Intelligence, Review Activity, and Integration pages. Issue detected at 12:02 CST, resolved by 17:17 CST.

**Time to Resolution:** \~5 hours    
**Severity:** P2    
**Root Cause:** UNCONFIRMED - Infrastructure/shared service failure

## Timeline

**12:02 CST** - INCIDENT DETECTED (Admin Users page 500 errors)    
**12:14 CST** - Scope expands to organizations pages    
**13:45 CST** - Impact during customer demos reported    
**14:59 CST** - Fix deployment begins    
**16:16 CST** - Users page resolution confirmed    
**16:38-16:54 CST** - Market Intelligence, integrations, review activity also failing    
**17:17 CST** - ALL ISSUES RESOLVED

## Root Cause

**Affected Pages:** Admin Users, Market Intelligence, Review Activity, Integrations (Slack, LinkedIn, etc.)

**Pattern:** Multiple MyG2 endpoints failing simultaneously suggests shared infrastructure dependency failure.

**Root Cause:** UNCONFIRMED - Need engineering team documentation

## Impact

* Multiple customer organizations unable to manage users
* Sales calls disrupted (LinkedIn demo, Market Intelligence demo)
* Integration configuration unavailable
* CSM productivity impacted

## Resolution

Fixed by Jack Shuff and Travis Buckley. Specific mechanism not documented.

## Lessons Learned

1. MyG2 is critical customer-facing infrastructure
2. Cascading failures suggest shared dependency
3. Internal user detection is slow
4. No visibility into fix details creates recurrence risk

## Action Items

[ac:task-list](#)  
[ac:task](#)  
[ac:task-id](#)1</ac:task-id>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Implement MyG2 synthetic monitoring (Aaron - Nov 2025)</span></ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)2</ac:task-id>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Document root cause with engineering (Engineering - This week)</span></ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)3</ac:task-id>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Implement MyG2 error rate alerting (Aaron - Nov 2025)</span></ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)4</ac:task-id>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Map MyG2 architecture dependencies (Engineering - Q1 2026)</span></ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)5</ac:task-id>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)<span class="placeholder-inline-tasks">Create MyG2 regression test suite (Engineering QA - Q1 2026)</span></ac:task-body>  
</ac:task>  
</ac:task-list>

---

**Author:** Aaron Henderson | **Date:** Nov 5, 2025 | **Incident:** Aug 27, 2025    
**Contributors:** Jack Shuff, Travis Buckley, Tomas Caraccia

_Note: RCA created retroactively from Slack. Root cause details need engineering team input._
