---
source_incident: ""
source_title: "DDoS / Traffic Incident"
generated: 2026-03-28
last_updated: 2026-03-28
confluence_page_id: ""
---

# DDoS / Traffic Incident

---

## Core Principles

- **Proactive > Reactive**: Cloudflare WAF rules, New Relic alerts, and Uptime Kuma monitors should be configured before an incident occurs, not during one.
- **Layer Defense**: Cloudflare -> ALB -> Auto Scaling -> EKS. Each layer adds resilience. Know which layer is under attack before acting.
- **Document Everything**: Every decision, metric, and action goes into the Rootly incident ticket in real time.

---
## Is this playbook for you?

This playbook is for responding to suspected DDoS attacks or abnormal traffic events impacting G2 production services.

You might be here because:

- Uptime Kuma is alerting on one or more production endpoints
- New Relic shows a sudden spike in error rates, response times, or request volume
- Users or customers are reporting widespread slowness or outages
- Cloudflare is logging an unusually high volume of blocked or challenged requests

> 💡 **Key info:** Before assuming a DDoS attack, rule out a bad deploy, a traffic spike from a legitimate event (product launch, sales campaign), or a Cloudflare/AWS service disruption. Confirm the incident is real and understand its scope before escalating.

---

## Pre-Incident Preparation Checklist

These should be in place **before** an attack occurs:

- [ ] Cloudflare WAF managed rulesets enabled on all production zones
- [ ] Cloudflare DDoS protection (L7) set to at least "Medium" sensitivity
- [ ] Uptime Kuma monitors configured for all production endpoints
- [ ] New Relic alerts configured for error rate and response time baselines
- [ ] Coralogix log ingestion active for all production services
- [ ] ALB access logs shipping to S3
- [ ] Auto Scaling configured on EKS node groups with appropriate min/max thresholds
- [ ] Rootly incident template and war room process documented
- [ ] On-call rotation current in Rootly

---

## 1️⃣ Step 1: Verify the outage

*Confirm the issue is real and understand its scope before escalating or acting.*

### Confirm the incident

1. Check [Uptime Kuma](https://uptime.tools.g2.com/dashboard) — confirm which monitors are red and since when.
2. Open [New Relic APM](https://one.newrelic.com) → **Summary** — look for response time or error rate spikes vs. baseline.
3. Check [Cloudflare dashboard](https://dash.cloudflare.com) → **Analytics → Traffic** — look for request volume anomalies and high challenge/block rates in Firewall Events.
4. Rule out non-attack causes:
   - Recent deploys — check ArgoCD or deployment history
   - Scheduled traffic spikes — sales events, marketing launches, partner integrations
   - Cloudflare or AWS service disruption — check [Cloudflare Status](https://www.cloudflarestatus.com) and [AWS Health Dashboard](https://health.aws.amazon.com)

> 📝 **Note:** If Cloudflare or AWS is experiencing a confirmed service disruption, assess severity before proceeding. Even a vendor outage may warrant a Rootly incident if G2 users are actively impacted.

> 📋 **See also:** [Assess Severity](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122307596/Assess+Severity) — use this to determine whether to declare a Rootly incident (SEV-0) or open a Salesforce case (SEV-1/2/3), including the live event exception and IC engagement steps.

---

## 2️⃣ Step 2: Engage support

> 📋 **See also:** [Engage Support](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122078231/Engage+Support) — how to find the owner, what to say, where to communicate, and update cadence.

### Incident Commander

A DDoS or major traffic incident always warrants an Incident Commander — page one immediately after declaring the Rootly incident.

- Page using `/incident page` in Slack
- The IC is the **single decision-maker** for the duration — they do not investigate directly
- No action on production systems without IC direction

> 📋 **See also:** [Incident Response Roles](sre-playbooks/02-incident-response-roles.md) — full IC, Deputy, Scribe, SME, and Liaison role definitions and RACI.

### External comms

DDoS incidents are customer-facing by nature. Keep external communication minimal and factual:

- Customer Liaison drafts status page copy in the incident channel; IC approves before anything is posted externally
- Update cadence for external comms: every **30 minutes** until resolved
- Never speculate on root cause externally — "We are investigating elevated error rates" is always sufficient until resolved

---

## 3️⃣ Step 3: Investigate

*Gather the information needed to diagnose root cause and identify the attack vector.*

### Gather evidence

Collect from each layer before drawing conclusions:

| Source | What to look for |
|---|---|
| **Cloudflare Firewall Events** | Spike in blocked/challenged requests; source IP/ASN distribution; URI patterns; challenge solve rate |
| **Cloudflare Analytics → Traffic** | Total requests vs. baseline; cache hit ratio drop; bandwidth spike |
| **New Relic APM** | Response time spike, error rate by transaction, slow transaction traces |
| **New Relic Errors Inbox** | New error classes in the last 15–30 minutes |
| **Coralogix** | Application-level errors, rate limit logs, upstream timeout messages |
| **ALB Access Logs** | Request counts, 4xx/5xx distribution, target response times (S3 bucket — query via Athena if volume is high) |
| **kubectl events** | `kubectl get events -n <namespace> --sort-by='.lastTimestamp' \| tail -20` — OOMKills, pod restarts, pending pods |

### Identify attack signatures

Look for:

- Unusually high request rate from a narrow IP range or ASN
- Spike in 4xx errors (credential stuffing, scraping) or 5xx errors (server overwhelmed)
- Unrecognized or malformed URL paths in Cloudflare or ALB logs
- Abnormal POST body patterns or unexpected query parameters at high volume
- High CPU or memory on EKS nodes despite Auto Scaling activity

---

## 4️⃣ Step 4: Remediate

*Apply the fix. Choose the right method based on what the evidence shows.*

### 🔧 Method 1: Cloudflare WAF mitigations (recommended)

1. Log in to [Cloudflare dashboard](https://dash.cloudflare.com) and select the affected zone.
2. Go to **Security → WAF**.
3. If the attack originates from identifiable IPs or ASNs: create a **Custom Rule** to block or challenge those sources.
4. If the attack is a broad HTTP flood: increase the **DDoS protection sensitivity** (Security → DDoS → HTTP DDoS attack protection → Override → set to High).
5. If the attack targets a specific path: create a **Rate Limiting rule** on that path.

> ⚠️ **Warning:** All Cloudflare configuration changes should go through Terraform in `infrastructure/terraform/cloudflare`. Emergency console changes made during an incident must be tracked in a Jira ticket and reconciled in Terraform post-incident.

> 📋 **See also:** [IC Prerequisites](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122405889/IC+Prerequisites) — access checklist including Cloudflare, Terraform, and infrastructure access required before acting on production systems.

### 🔧 Method 2: ALB and infrastructure mitigations

If the attack is bypassing Cloudflare (direct-to-origin traffic):

1. Confirm ALB security groups only accept traffic from Cloudflare IP ranges — if not, lock them down immediately.
2. Verify EKS Auto Scaling is active and node groups are scaling out to absorb load.
3. If a specific pod or service is the target, consider temporarily rate-limiting or isolating it from the rest of the mesh.

---

## 5️⃣ Step 5: Verify the fix

*Confirm the issue is resolved before declaring done.*

### Confirm mitigation effectiveness

Compare pre- and post-mitigation metrics in Cloudflare Analytics and New Relic:

| Outcome | Status | Action |
|---|---|---|
| Request rate back to baseline, error rates normal, Uptime Kuma green | ✅ Attack subsided | Continue monitoring for 30 minutes before closing |
| Traffic still elevated but service is available | ⚠️ Partially mitigated | Monitor closely — attack vector may pivot; hold the incident open |
| Service still unavailable or error rates still high | ❌ Not mitigated | Return to Step 3 — re-analyze logs, check for attack vector change |

### Post-mitigation monitoring checklist

- [ ] Uptime Kuma monitors back to green for all affected endpoints
- [ ] New Relic error rate and response time back to pre-incident baseline
- [ ] Cloudflare block/challenge counts stabilizing (not still climbing)
- [ ] No new anomalous traffic patterns emerging
- [ ] EKS pods healthy — no new OOMKills or crash loops

---

## 6️⃣ Step 6: Wrap up

> 📋 **See also:** [Incident Resolution](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6121947153/Incident+Resolution) — the shared wrap-up procedure covering Rootly close-out, stakeholder comms, follow-up tickets, and post-mortem assessment.

DDoS-specific items to complete before or alongside that checklist:

- [ ] If a Cloudflare or AWS support case was opened: update it with resolution details and close it
- [ ] Open Jira tickets for any emergency Cloudflare WAF or rate-limiting rules applied via the console — these must be reconciled in Terraform post-incident
- [ ] Document what attack vector was used and what mitigation worked in the Rootly incident record — this is essential post-mortem input
- [ ] Review whether any Pre-Incident Preparation Checklist items at the top of this playbook need updating based on what was found

### Reviewer Sign-off

| Reviewer | Role | Status | Date | Notes |
|---|---|---|---|---|
| Ankesh Thukar | | ⏳ Pending | — | |
| Patrick Arnett | | ⏳ Pending | — | |
| Flavius Buzila | | ⏳ Pending | — | |
| Jack Shuff | | ⏳ Pending | — | |
| Dushyant Rahagandale | | ⏳ Pending | — | |
| Tomas Caraccia | | ⏳ Pending | — | |

---

## Reference

| Item | Value |
|---|---|
| Cloudflare Dashboard | https://dash.cloudflare.com |
| Cloudflare Status | https://www.cloudflarestatus.com |
| AWS Health Dashboard | https://health.aws.amazon.com |
| New Relic APM | https://one.newrelic.com |
| Coralogix | https://g2.app.coralogix.us |
| Uptime Kuma | https://uptime.tools.g2.com/dashboard |
| Rootly | Slack — `/rootly incident` |
| Outages channel | `#911` |
| Related playbooks | [Uptime Kuma Alert](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6097338384/Uptime+Kuma+Alert), [Incident Resolution](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6121947153/Incident+Resolution) |
