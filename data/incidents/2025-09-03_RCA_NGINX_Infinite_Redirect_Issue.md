# P2 RCA: NGINX Infinite Redirect Issue - Admin and Site-Wide Access Failure

## Executive Summary

On September 3, 2025, G2 experienced NGINX infinite redirect errors preventing access to [admin.g2.com](http://admin.g2.com) and affecting site-wide access. The issue was caused by a configuration change to NGINX ingress annotations.

**Time to Resolution:** \~2 hours    
**Severity:** P2    
**Root Cause:** NGINX ingress configuration error

## Timeline

**Sep 3, 18:14 CST** - Alex Rettberg reports [admin.g2.com](http://admin.g2.com) bad gateway    
**18:15 CST** - Dan Knox confirms: "we are on it"    
**18:17 CST** - Workaround identified: Direct URL [https://admin.g2.com/admin](https://admin.g2.com/admin) works    
**18:19 CST** - Jack Shuff deploys fix    
**18:19 CST** - All cleared    
**20:15 CST** - Aaron Henderson posts RCA to Jira: SR-140

## Root Cause

NGINX ingress annotation misconfiguration causing infinite redirect loops. Jack Shuff identified and quickly fixed the configuration error.

**Technical Details:**

* Configuration change impacted NGINX routing
* Caused redirect loops preventing page load
* Admin access primarily affected


## Impact

* [admin.g2.com](http://admin.g2.com) temporarily inaccessible
* Internal operations disrupted
* Quick resolution prevented extended impact

## Resolution

Jack Shuff deployed configuration fix. Site access restored within \~2 hours.

**Post-Incident Discussion:**

* Code review requirements became blocker (only 3 US members)
* Recommendation: Add more devops reviewers or adjust requirements
* Possible removal of problematic app-root annotation

## Action Items

[ac:task-list](#)  
[ac:task](#)  
[ac:task-id](#)1</ac:task-id>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)Add more devops code reviewers or adjust requirements (Platform - Q4 2025)</ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)2</ac:task-id>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)Review NGINX configuration change process (Platform - Q4 2025)</ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)3</ac:task-id>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)Consider removing problematic app-root annotation (Engineering - Q1 2026)</ac:task-body>  
</ac:task>  
</ac:task-list>

---
**Author:** Aaron Henderson | **Date:** Nov 5, 2025 | **Incident:** Sep 3, 2025    
**Jira:** SR-140 | **Resolver:** Jack Shuff