# P2 RCA: Admin Approval Page Extreme Slowness

## Executive Summary

October 7, 2025: Admin Approval page experienced extreme slowness (1-2 minute load times) impacting review moderation efficiency.

**Severity:** P2 | **Root Cause:** Elasticsearch performance issue

## Timeline

**Oct 7, 08:34 CST** - Swapnil Patil reports slowness affecting moderation    
**09:48 CST** - Ajeet Kumar identifies: "Problem is around ElasticSearch"    
**Resolution:** Not clearly documented

## Root Cause

Elasticsearch performance degradation affecting approval page queries.

## Impact

* Review moderation team productivity impacted
* 1-2 minute page load times
* Actions (lock/unlock reviews) severely delayed

## Lessons Learned

Elasticsearch performance directly impacts operational efficiency.

## Action Items

[ac:task-list](#)  
[ac:task](#)  
[ac:task-id](#)1</ac:task-id>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)Document ES root cause and resolution (Ajeet - This week)</ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)2</ac:task-id>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)Add ES performance monitoring for approval queries (Aaron - Q4 2025)</ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)3</ac:task-id>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)Optimize approval page ES queries (Engineering - Q1 2026)</ac:task-body>  
</ac:task>  
</ac:task-list>

---

**Author:** Aaron Henderson | **Date:** Nov 5, 2025 | **Incident:** Oct 7, 2025
