# P1 RCA: Grids Not Showing on Category Pages - Major Sitewide Issue

## Executive Summary

October 10, 2025: All grids on all category pages failed to display products. \~70% of categories affected by failed grid scoring job overnight.

**Severity:** P1 (major sitewide, customer-facing)    
**Resolution Time:** \~2 hours

## Timeline

**Oct 10, 17:24 CST** - Samantha Galinsky reports grids not showing, customers emailing    
**17:32 CST** - Jessica Condupa on strategy call, customer asking about placement    
**17:38 CST** - Dan Knox: "We will take a look"    
**17:57 CST** - Aaron Henderson identifies: "70% of categories failed in grid scoring job last night. Nic kicked off job \~2 hours ago, will take \~2 more hours"    
**19:07 CST** - RESOLVED - Aaron: "Incident resolved"    
**Oct 11, 05:17 CST** - Post mortem added to Rootly

## Root Cause

Grid scoring batch job failure overnight. \~70% of categories failed to score, causing grids to be empty.

## Impact

* All live grids on category pages showed no products
* Customer strategy calls impacted
* Market presence data in my.g2 not loading
* Major customer visibility issue

## Resolution

Nic Cejda manually re-kicked grid scoring job. 2-hour runtime to completion.

**Heroes:** Team worked 2-hour Zoom call on Friday afternoon / 4am (APAC time)

## Lessons Learned

1. Grid scoring job failures have massive customer impact
2. Need automated alerting on batch job failures
3. Manual re-kick required (should be automated retry)

## Action Items

[ac:task-list](#)  
[ac:task](#)  
[ac:task-id](#)1</ac:task-id>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)Add monitoring/alerting for grid scoring job failures (Aaron - Q4 2025)</ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)2</ac:task-id>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)Implement auto-retry for failed grid scoring (Engineering - Q1 2026)</ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)3</ac:task-id>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)Document why 70% failed (Engineering - This week)</ac:task-body>  
</ac:task>  
</ac:task-list>

---

**Author:** Aaron Henderson | **Date:** Nov 5, 2025 | **Incident:** Oct 10, 2025    
**Rootly:** [https://rootly.com/account/retros/grids-not-showing](https://rootly.com/account/retros/grids-not-showing)
