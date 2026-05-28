# DataDome Bot Protection - Integration Guide

**Last Updated:** November 20, 2025
**Owner:** Information Security / Platform SRE
**Status:** Integration capability identified, Rootly migration pending

---

## What is DataDome?

DataDome is G2's bot protection and web application security platform that operates at the edge layer, protecting against automated attacks before they reach our applications.

**Layer:** Edge security (between Cloudflare and applications)
**Primary Contacts:** John Wheeler (InfoSec), Rachael Hill (InfoSec)
**Dashboard:** https://app.datadome.co/dashboard

---

## What DataDome Protects Against

**Bot Attacks:**
* Credential stuffing (stolen login attempts)
* Account takeover automation
* Web scraping and data harvesting
* Inventory scalping bots
* Click fraud

**DDoS & Abuse:**
* Distributed denial of service attacks
* API abuse and excessive requests
* Form spam and comment spam

**Security Threats:**
* Automated attack patterns
* Suspicious bot traffic
* Malicious user agents

---

## Current Configuration

### Protection Scope

DataDome protects G2 domains including:
* login.g2.com (credential protection)
* api.g2.com (API abuse prevention)
* www.g2.com (scraping prevention)
* my.g2.com (account protection)

### API Keys (6 configured)

**Active Keys:**
* Client-side Key (public, used in JavaScript)
* Init. Server-side Key (private, server integration)
* CF Server Side Key (Cloudflare integration)
* Management API Key - Read-Only Access
* 2025-11-07 datadome-read-only (most recent)

**Integration Method:** Cloudflare Worker integration

---

## Incident Triage Usage

DataDome is **#3 priority** in Production Incident Triage Playbook:

**Check DataDome when:**
1. Suspected bot attack
2. Unusual traffic patterns
3. Login/authentication issues
4. API rate limiting triggered
5. Security incidents

**Tool Priority Order:**
1. New Relic Errors Inbox
2. New Relic APM
3. **DataDome** ← Bot attacks, security threats
4. Cloudflare
5. CoraLogix

---

## Webhook/Alert Configuration

### Current State

**Webhooks Configured:** 0 (as of November 20, 2025)

**Feature Availability:** Corporate/Enterprise plans (G2 appears to have access based on UI)

### Available Alert Integrations

DataDome supports webhooks to:
* Custom (generic webhook - recommended for Rootly)
* PagerDuty (native integration)
* Slack
* Datadog Events
* Opsgenie
* Microsoft Teams
* Splunk On-Call

**Recommendation:** Use **"Custom"** payload type for Rootly Generic Webhook

---

## Rootly Migration - To Be Configured

### Step 1: Create Rootly Service

* **Name:** Security Monitoring - DataDome
* **Escalation Policy:** SRE 24/7 Coverage (primary) or Dept-642 (IS)

### Step 2: Create Rootly Alert Source

* Type: Generic Webhook
* **Field Mapping (JSONPath):**
    * Alert Name: `$.THREAT_NAME`
    * Description: `$.HEADER_TEXT`
    * Endpoint: `$.ENDPOINT_NAME`
    * Start Time: `$.START_DATETIME`
    * Duration: `$.ATTACK_DURATION`
    * Request Count: `$.ATTACK_REQUESTS_COUNT`
    * Peak Speed: `$.NOTIFICATION_PEAK_SPEED`
    * IP Count: `$.IP_COUNT`

### DataDome Payload Structure

```json
{
  "ACCOUNT_NAME": "G2",
  "IS_PROTECTED": "true",
  "THREAT_NAME": "Credential Stuffing",
  "ENDPOINT_NAME": "login.g2.com",
  "ATTACK_DURATION": "15 minutes",
  "START_DATETIME": "2025-11-20T15:30:00Z",
  "ATTACK_REQUESTS_COUNT": "1523",
  "NOTIFICATION_PEAK_SPEED": "150/min",
  "IP_COUNT": "45"
}
```

---

## Historical Incidents

### September 3, 2025 - Show More Buttons EU

* **Incident:** EU-region users unable to click "Show More" buttons
* **Duration:** 3 weeks
* **Resolution:** Fixed via DataDome/Cloudflare configuration
* **Root Cause:** DataDome or Cloudflare blocking legitimate EU traffic
* **Lesson:** DataDome can impact user experience if misconfigured. Need proactive alerting when protection rules change or block legitimate users.

---

## Integration Architecture

### Current Protection Flow

```
External Traffic
    ↓
Cloudflare (CDN, DDoS Layer 1)
    ↓
DataDome (Bot Protection Layer 2)
    ↓
[If attack detected] → Block/Challenge
    ↓
[If legitimate] → Allow through
    ↓
G2 Applications (www, api, admin, my.g2)
```

---

## Next Steps

### Immediate Actions
- [ ] Create "Security Monitoring - DataDome" service in Rootly
- [ ] Create Generic Webhook alert source in Rootly
- [ ] Configure field mapping with JSONPath
- [ ] Get Rootly webhook URL

### Configuration
- [ ] Add webhook in DataDome dashboard
- [ ] Configure for "All threats" initially
- [ ] Test webhook delivery to Rootly

### Documentation
- [ ] Document Cloudflare Worker DataDome integration
- [ ] Create attack response playbook
- [ ] Add DataDome to incident triage procedures

---

## Key Contacts

| Role | Name | Responsibility |
| --- | --- | --- |
| **Head of Security** | John Wheeler | DataDome admin, configuration decisions |
| **InfoSec Lead** | Rachael Hill | Attack response, policy decisions |
| **InfoSec Team** | Ben Miljkovic | Attack investigation, configuration |
| **SRE Lead** | Aaron Henderson | Rootly integration, monitoring setup |

---

**Status:** Webhook capability available, configuration pending
**Migration Priority:** Medium (new monitoring, not migrating existing)
