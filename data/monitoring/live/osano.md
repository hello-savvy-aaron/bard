# Osano

## Executive Summary

**Osano** is G2's Cookie Consent Management Platform (CMP) that enforces privacy compliance by controlling which third-party scripts and cookies can execute on G2's digital properties.

**Key Facts:**

* **Purpose**: Privacy compliance (GDPR, CPRA, LGPD, PIPEDA) and cookie/script management
* **Administrators**: John Wheeler (Head of Security), Allie Navari (Privacy Manager)
* **Current Mode**: Strict Mode (as of September 29, 2025)
* **Scope**: All G2 domains (g2.com, learn.g2.com, sell.g2.com, my.g2.com, etc.)
* **Rule Count**: 1000+ rules (undergoing consolidation)
* **Change Management**: [COOK Jira workflow](https://g2crowd.atlassian.net/jira/core/projects/COOK/list) required for all script/cookie changes

⚠️ **Critical Warning**: Osano rule changes can cause immediate, production-impacting outages if not properly tested and documented.

---

## Operational Modes

### Strict Mode (Current)

**Status**: Active since September 29, 2025

**How it works:**
* All scripts and cookies are **blocked by default**
* Scripts only execute if they are explicitly classified, match an Osano rule, and user has granted appropriate consent

---

## How Osano Works

### Script Classifications

| Classification | Description | Consent Required? |
| --- | --- | --- |
| **ESSENTIAL** | Required for basic site functionality | No |
| **ANALYTICS** | Track site usage and performance | Yes (EU) |
| **MARKETING** | Advertising and remarketing | Yes |
| **PERSONALIZATION** | Customize user experience | Yes |
| **BLACKLISTED** | Prohibited/malicious scripts | N/A (always blocked) |

---

## Common Issues & Historical Incidents

### November 3-4, 2025: sell.g2.com Navigation Outage ⚠️ MAJOR

* **Symptoms**: Complete loss of interactive functionality on sell.g2.com
* **Root Cause**: 6 HubSpot script rules removed during consolidation
* **Detection Delay**: ~24 hours
* **Resolution Time**: 46 minutes from detection
* **Full RCA**: https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5116690433

### October 14, 2025: Admin Panel Breakage

* **Symptoms**: admin.g2.com not loading after Osano synchronous loading change
* **Root Cause**: Main application JS blocked until classified

### July 7, 2025: Unplanned Strict Mode Activation

* **Symptoms**: Forms not loading, site functionality broken
* **Root Cause**: Osano unexpectedly switched to Strict Mode

---

## Change Management Process

### Cookie Categorization Workflow

**Jira Project**: [COOK](https://g2crowd.atlassian.net/jira/core/projects/COOK/list)

**Workflow Stages:**
1. **Submitted** - Requester creates COOK ticket
2. **Review** - Privacy team reviews
3. **In Progress** - Classification performed, testing
4. **Awaiting Approval** - Internal approvals, verify on mirror.g2.com
5. **Approved** - Ready for QA testing
6. **Acceptance** - All validations pass
7. **Done** - Deployed and verified

### Emergency Rollback Procedure

1. Open #911 Slack incident
2. Engage John Wheeler and/or Allie Navari
3. Check Osano discovery for blocked scripts
4. Add missing script rules as Essential (temporarily)
5. Publish changes, wait 5-10 minutes for propagation
6. Verify with hard refresh
7. Create COOK tickets for temporary rules

---

## Troubleshooting Guide

### Step 1: Confirm Osano is the Issue

* Block Osano.js in browser temporarily
* If functionality returns → Osano is blocking required script

### Step 2: Identify Blocked Scripts

* Open Developer Tools → Console — look for blocked/failed script loads
* Log into Osano dashboard → Consent Management → Discovery

### Step 3: Quick Fix (Temporary)

1. Create Emergency Essential Rule (Classification: ESSENTIAL)
2. Wait 5-10 minutes for propagation
3. Hard refresh (Ctrl+F5) and test
4. Create COOK Ticket for proper classification workflow

---

## Monitoring & Alerting

### Current State (As of November 2025)

**Monitoring Gaps:**
* ❌ No synthetic checks for interactive elements (navigation, forms)
* ❌ No alerting on Osano script blocking
* ❌ Manual detection via user reports

**Existing Monitoring:**
* ✅ ~30 New Relic synthetic checks (general site availability)
* ✅ Rootly incident management integration

### Planned Improvements (Q4 2025 - Q1 2026)

1. **Synthetic Monitoring for Critical Paths** — sell.g2.com navigation, my.g2.com account functionality
2. **Osano Script Blocking Alerts** — Alert on spike in blocked script requests
3. **Osano Dashboard Development** — Metrics: blocked scripts by domain, discovery trends

---

## Key Contacts

| Role | Name | Slack |
| --- | --- | --- |
| Head of Security | John Wheeler | @jwheeler |
| Privacy Manager | Allie Navari | @anavari |
| SRE - Platform Team | Aaron Henderson | @ahenderson |
| Platform Manager | Tomas Caraccia | @tcaraccia |
| Marketing Operations | Priyesh Kumar | @priyesh |

---

## Quick Reference Card

**Emergency:** #911 Slack → @jwheeler or @anavari
**Change Questions:** #cookie-compliance Slack
**COOK Ticket Issues:** @anavari (Privacy Manager)

---

**Document Version**: 1.0
**Last Updated**: November 5, 2025
**Next Review Date**: February 2026
