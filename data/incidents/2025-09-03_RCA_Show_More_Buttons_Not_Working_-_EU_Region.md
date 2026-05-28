# P3 RCA: Show More Buttons Not Working - EU Region Issue

## Executive Summary

Starting \~3 weeks before September 3, 2025, G2 employees in the EU/EMEA region experienced non-functional "Show More" buttons across all G2 profiles. Investigation revealed this was likely an Osano or regional blocking issue affecting EU users.

**Time to Detection:** \~3 weeks (gradual user reports)    
**Time to Resolution:** September 23, 2025    
**Severity:** P3 (regional issue, customer impact confirmed)

## Timeline

**\~Mid-August 2025** - Issue begins (retrospectively reported)    
**Sep 3, 16:32 CST** - Seb McGinley (London) reports issue in #911    
**16:36-16:38 CST** - US team unable to replicate (Chrome, Arc browser work fine)    
**16:57 CST** - Aaron Henderson suspects regional issue, requests EU office confirmation    
**Sep 4, 15:11 CST** - Seb confirms: Multiple EU team members affected (Pramila, Monty, others)    
**Sep 16, 08:59 CST** - Seb escalates: "Wider problem... worry it extends to traffic outside G2"    
**Sep 22, 13:47 CST** - Customer (EcoVadis) also affected - confirms external impact    
**Sep 22, 14:10 CST** - Aaron begins working with Datadome and Cloudflare    
**Sep 23, 08:33 CST** - RESOLVED - Seb confirms buttons working

## Root Cause

**Hypothesis:** EU-specific Osano cookie consent rules or Cloudflare/Datadome blocking

**Pattern:**

* EU users affected (London office)
* US users unaffected
* Tried clearing cookies, incognito - didn't help
* Customer also affected (EcoVadis)

**Resolution Method:** Unknown - resolved after Aaron engaged Datadome/Cloudflare

## Impact

* EU employees unable to view expanded content on profiles
* Customer demonstrations impaired
* External EU customers also affected
* \~3 week duration before escalation

## Lessons Learned

1. Regional issues hard to detect (US/EU split)
2. Osano strict mode may have EU-specific impacts
3. Customer-facing impact took weeks to escalate
4. Need regional testing for EU privacy rules

## Action Items

[ac:task-list](#)  
[ac:task](#)  
[ac:task-id](#)1</ac:task-id>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)Document root cause and resolution method (Aaron - This week)</ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)2</ac:task-id>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)Implement EU-region synthetic monitoring (Aaron - Q1 2026)</ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)3</ac:task-id>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)Review Osano EU rules vs US rules (John Wheeler - Q4 2025)</ac:task-body>  
</ac:task>  
</ac:task-list>

---

**Author:** Aaron Henderson | **Date:** Nov 5, 2025 | **Incident:** Sep 3-23, 2025    
**Affected Region:** EU/EMEA | **Resolver:** Aaron Henderson (with Datadome/Cloudflare)
