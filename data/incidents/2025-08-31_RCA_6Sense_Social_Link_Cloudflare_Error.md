# P3 RCA: 6Sense Social Link Error - Cloudflare Blocking Mobile Traffic

## Executive Summary

On August 31, 2025, 6Sense's social media marketing campaign linking to their G2 review page encountered Cloudflare blocking errors on mobile devices. The issue was intermittent and device-specific (mobile affected, desktop mostly worked).

**Time to Detection:** Immediate (CSM discovered)    
**Time to Resolution:** Multi-day investigation, unclear final resolution    
**Severity:** P3 (external marketing impact, not G2 infrastructure)

## Timeline

**Aug 31, 17:14 CST** - Incident reported by Sydney Sloan    
**17:16-17:22 CST** - URL testing begins, inconsistent reproduction    
**18:40 CST** - Patrick Arnett confirms: Fresh incognito fails consistently, works after params removed    
**18:58 CST** - John Wheeler confirms: Desktop works, Mobile fails with "NSURL ErrorBadURL"    
**Sep 2, 15:49 CST** - Dan Knox: "Continuing to dive into this... don't yet have answer"

## Root Cause

**Affected URL:** G2 review page with UTM parameters from 6Sense's Oktopost social tracking  
**Pattern:**

* Mobile: Cloudflare blocker / Bad URL error
* Desktop: Mostly works, fails in fresh incognito
* Works after UTM parameters removed

**Hypothesis:** Cloudflare or URL validation rejecting complex UTM parameter strings, possibly mobile user-agent specific

**Root Cause:** UNCONFIRMED - Investigation ongoing as of Sep 2

## Impact

* External marketing campaign link failures
* 6Sense customer unable to drive social traffic to G2
* Mobile users primarily affected (largest traffic source for social)

## Lessons Learned

1. UTM parameter handling needs testing across devices
2. Cloudflare rules may impact marketing campaigns
3. Mobile-specific issues harder to debug

## Action Items

[ac:task-list](#)  
[ac:task](#)  
[ac:task-id](#)1</ac:task-id>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)Document final resolution and root cause (Engineering - When complete)</ac:task-body>  
</ac:task>  
[ac:task](#)  
[ac:task-id](#)2</ac:task-id>  
[ac:task-status](#)incomplete</ac:task-status>  
[ac:task-body](#)Test UTM parameter limits across devices (Engineering - Q1 2026)</ac:task-body>  
</ac:task>  
</ac:task-list>

---

**Author:** Aaron Henderson | **Date:** Nov 5, 2025 | **Incident:** Aug 31, 2025    
_Note: Investigation ongoing, resolution unclear_
