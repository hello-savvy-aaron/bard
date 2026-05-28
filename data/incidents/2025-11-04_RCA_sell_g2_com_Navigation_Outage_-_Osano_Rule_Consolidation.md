# P2 Root Cause Analysis: [sell.g2.com](http://sell.g2.com) Navigation Failure Due to Osano Cookie Consent Rule Misconfiguration

## Executive Summary

On November 4, 2025, [sell.g2.com](http://sell.g2.com) experienced a complete navigation and interaction failure lasting approximately 24 hours. The incident was caused by inadvertent removal of essential HubSpot script rules during an Osano cookie consent rule consolidation effort on November 3, 2025.

**Time to Detection:** ~24 hours    
**Time to Mitigation:** 46 minutes    
**Time to Resolution:** 46 minutes    
**Severity:** P2

## Timeline of Events

**November 3, 2025 - Afternoon**

* John Wheeler performs rule consolidation in Osano
* Six critical HubSpot script rules inadvertently removed
* [sell.g2.com](http://sell.g2.com) navigation and interactive elements cease functioning

**November 4, 2025 - 17:36 UTC** - INCIDENT DETECTED

* G2 employee reports navigation failure
* Rootly incident created

**17:38 UTC** - Aaron Henderson acknowledges alert

**18:10-18:20 UTC** - MITIGATION DISCOVERED

* Missing script rules identified through Osano discovery
* Six HubSpot script rules added back

**18:22 UTC** - RESOLUTION

* Functionality confirmed restored

## Root Cause

Six essential HubSpot scripts required for [sell.g2.com](http://sell.g2.com)'s interactive functionality were removed from Osano's allow list during consolidation:

1. prefetch.js
2. Template script (sell-specific)
3. Main nav script
4. app.min script
5. Template G2scripts.min
6. Additional HubSpot script

## Why It Broke

1. **Lack of Script Inventory** - No comprehensive manifest of required scripts per subdomain
2. **Subdomain-Specific Dependencies** - Scripts unique to [sell.g2.com](http://sell.g2.com)
3. **Rule Consolidation Without Verification** - No systematic verification process
4. **Insufficient Documentation** - Rules lacked subdomain/function documentation
5. **No Automated Testing** - No synthetic monitoring for interactive elements

## Why It Wasn't Caught Earlier

1. **No Synthetic Monitoring** - No checks for [sell.g2.com](http://sell.g2.com) navigation/buttons/forms
2. **Production-Only Testing** - No HubSpot staging environment
3. **24-Hour Detection Delay** - Low off-hours traffic, no automated alerting
4. **No Pre-Deployment Validation** - Direct production deployment
5. **Manual Inspection Insufficient** - Browser inspection inadequate for diagnosis

## Impact

* **Services Impacted**: [sell.g2.com](http://sell.g2.com) (navigation, forms, buttons, registration)
* **Services Unaffected**: [learn.g2.com](http://learn.g2.com), [resource.g2.com](http://resource.g2.com), [company.g2.com](http://company.g2.com), [g2.com](http://g2.com)
* **Customer Impact**: Unknown - traffic analysis pending
* **Revenue Impact**: Potential lead generation and conference registration disruption

## Resolution

### Immediate Fix

John Wheeler added six HubSpot script rules to Osano allow list, published at 18:20 UTC.

### Long-term Fixes

1. Script inventory creation (Priyesh Kumar)
2. Documentation enhancement (John Wheeler)
3. Subdomain consolidation (Mike Puglielli)
4. Synthetic monitoring implementation (Aaron Henderson)
5. Change management process (John Wheeler / Allie Navari)

## Lessons Learned

1. **Inventory is Essential** - Comprehensive script documentation prevents consolidation errors
2. **Synthetic Monitoring Critical** - 24-hour delay demonstrates need for automated validation
3. **Production-Only Requires Caution** - Extra care needed without staging
4. **Subdomain Complexity** - 20+ subdomains create maintenance burden
5. **Silent Failures Dangerous** - JavaScript failures without visible errors go undetected
6. **Discovery ≠ Prevention** - Osano discovery is detective, not preventive
7. **Cross-Functional Awareness** - Security changes impacted marketing dependencies

## Action Items

### Critical (1-2 sprints)

- [ ] Deploy [sell.g2.com](http://sell.g2.com) synthetic monitoring (Aaron - End Nov)
- [ ] Document added Osano rules (John - This week)
- [ ] Create script inventory for [sell.g2.com](http://sell.g2.com) (Priyesh - Mid-Nov)
- [ ] Audit existing synthetic checks (Aaron - End Nov)

### High Priority (3-6 sprints)

- [ ] Implement Osano change management (John/Allie - Dec)
- [ ] Expand synthetic monitoring coverage (Aaron - Q1 2026)
- [ ] Investigate HubSpot manifest export (Priyesh - Q1 2026)
- [ ] Implement Osano monitoring dashboards (Platform - Q1 2026)

### Strategic (Multi-quarter)

- [ ] Accelerate subdomain consolidation (Mike - Per Asana)
- [ ] Establish script management standards (John/Platform - Q2 2026)
- [ ] Implement Osano staging environment (John/Platform - Q2 2026)
- [ ] Enhance Osano alerting (Aaron/John - Q1-Q2 2026)

### Post-Incident Follow-up

- [ ] Quantify customer impact analysis (Aaron - This week)
- [ ] Assess revenue impact (Mike - This week)
- [ ] Share RCA with Platform/Engineering (Aaron - This week)
- [ ] Schedule 30-day progress review (Aaron - Early Dec)

---

**Author:** Aaron Henderson (SRE, Platform Team)    
**Date:** November 5, 2025    
**Contributors:** John Wheeler, Priyesh Kumar, Mike Puglielli

**Related Documentation:**

* [Osano Information Guide](https://g2crowd.atlassian.net/wiki/spaces/ISO/pages/%5BTBD%5D)
* [Cookie Categorization Process](https://g2crowd.atlassian.net/wiki/spaces/GP2/pages/4848517214)
* [Rootly Incident](https://root.ly/4n mgxd)
