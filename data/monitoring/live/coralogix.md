---
source_incident: ""
source_title: "Coralogix Alert Migration"
generated: 2026-03-28
last_updated: 2026-03-28
confluence_page_id: "6121652255"
---

# Coralogix Alert Migration

| Field | Value |
|---|---|
| Migration Date | November 20, 2025 |
| Status | ✅ Complete — 8 active alerts migrated to Rootly |
| Owner | Aaron Henderson (Platform SRE) |
| Integration | Log aggregation and security event monitoring |

---

## Migration Summary

Coralogix log monitoring alerts successfully migrated from PagerDuty to Rootly. Analysis revealed only 8 of 54 configured alerts have ever triggered, significantly simplifying migration scope.

| Metric | Value |
|---|---|
| Total Alerts Configured | 54 |
| Active Alerts (Migrated) | 8 (15%) |
| Inactive Alerts (Defense-in-Depth) | 46 (85%) |
| Migration Duration | 1 day |
| Testing Status | Validated, operational |

---

## Active Alerts Migrated to Rootly (8)

### 🔴 Priority 1 — Critical (1 alert)

| Alert | Last Triggered | Impact | Rootly Service | Escalation |
|---|---|---|---|---|
| Coralogix Data Usage Alert - Ingestion Blocked - G2 | Nov 6, 2025 | Complete logging loss | Infrastructure Monitoring - Coralogix | SRE 24/7 Coverage |

### 🟠 Priority 2 — High (5 alerts)

| Alert | Last Triggered | Rootly Service | Escalation |
|---|---|---|---|
| Amazon ElastiCache - Low Freeable Memory | Oct 20, 2025 | Infrastructure Monitoring - Coralogix | — |
| AWS CloudTrail - No Logs From AWS CloudTrail | Oct 20, 2025 | Security Monitoring - Coralogix | Dept-642 (IS) |
| Amazon S3 - Public Access Block Has Been Removed | Oct 23, 2025 | Security Monitoring - Coralogix | — |
| AWS IAM - Assume Role Policy Was Updated | Nov 12, 2025 | Security Monitoring - Coralogix | — |
| Github Team - A Repository Is Publicly Available | Nov 10, 2025 | Security Monitoring - Coralogix | — |

### 🟡 Priority 3 — Medium (2 alerts)

| Alert | Last Triggered |
|---|---|
| Flow Alert - AWS CloudTrail - Possible Anomaly Detected | Oct 23, 2025 |
| AWS CloudTrail - Service Control Policy Has Been Modified | Nov 12, 2025 |

---

## Inactive Alerts — Not Migrated (46)

These alerts have never triggered and were not migrated. An optional review with InfoSec is scheduled for Q1 2026.

| Priority | Count | Examples |
|---|---|---|
| P1 | 3 | Root Account Activity, Buyer Intents SLO, Sidecar Migration |
| P2 | 34 | AWS security compliance, infrastructure changes |
| P3 | 8 | EBS encryption, VM exports, lifecycle policies |
| P4 | 2 | Quota monitoring |
| P5 | 1 | NACL creation |

> 📝 **Note:** Review with InfoSec to determine which should be enabled, adjusted, or deprecated.

---

## Integration Configuration

### Rootly Webhook Setup

Method: Generic Webhook Alert Source with JSONPath field parsing.

**Field Mapping (JSONPath):**

| Field | JSONPath |
|---|---|
| Alert Name | `$.name` |
| Description | `$.description` |
| Log Text | `$.fields[?(@.key=='text')].value` |
| Priority | `$.fields[?(@.key=='priority')].value` |
| Application | `$.fields[?(@.key=='application')].value` |
| Subsystem | `$.fields[?(@.key=='subsystem')].value` |
| Source URL | `$.alert_url` |
| Hit Count | `$.fields[?(@.key=='hitCount')].value` |
| Source IP | `$.fields[?(@.key=='ipAddress')].value` |
| Source Host | `$.fields[?(@.key=='computer')].value` |

### Service Routing

| Service | Alerts | Escalation |
|---|---|---|
| Infrastructure Monitoring - Coralogix | Coralogix Data Usage (P1), ElastiCache Memory (P2) | SRE 24/7 Coverage |
| Security Monitoring - Coralogix | CloudTrail, S3, IAM, GitHub, SCP (6 alerts) | Dept-642 (IS) — Rachael Hill, Ben Miljkovic |

### Priority Mapping

| Coralogix Priority | Rootly Severity | Alert Count |
| --- | --- | --- |
| P1 | Critical | 1 |
| P2 | High | 5 |
| P3 | Medium | 2 |

---

## What Coralogix Monitors

| Category | Active Alerts | Coverage |
|---|---|---|
| AWS Security & Compliance | 6 | CloudTrail integrity, IAM policy changes, S3 public access, SCP modifications |
| AWS Infrastructure | 1 | ElastiCache memory utilization |
| Coralogix Platform Health | 1 | Log ingestion pipeline status (P1 — Critical) |
| Source Control Security | 1 | GitHub repository public exposure detection |

---

## Related Tickets

| Ticket | Description | Status |
|---|---|---|
| PE-435 | Route Coralogix Ingestion Alerts to Rootly | ✅ Done |
| PE-427 | Move All Operations from PagerDuty to Rootly (parent epic) | ✅ Done |
| PE-448 | Implement CoraLogix Quota Limits | Separate work |

---

## Next Steps (Q1 2026)

Schedule a review with the InfoSec team to evaluate the 46 never-triggered alerts and determine whether to:

- **Keep** — valuable defense-in-depth monitoring
- **Adjust** — alert conditions too specific; need tuning
- **Deprecate** — no longer relevant or duplicate coverage

Examples to review:
- AWS CloudTrail — Root Account Activity (P1) — never triggered
- AWS RDS — Unencrypted Database Created (P2) — never triggered
- Okta — Privilege Escalation Detection (P2) — never triggered

---

## Lessons Learned

1. **Alert analysis is critical** — 85% of configured alerts never triggered; migrate only what fires
2. **Generic Webhooks are flexible** — Rootly's JSONPath parsing eliminated the need for payload transformation
3. **Service routing matters** — Infrastructure vs. Security alerts require different escalation paths
4. **Field mapping provides context** — Rich incident details improve response effectiveness

---

## Reference

> See the consolidated reference index: [IC Prerequisites](../incidents/operations/prerequisites.md#reference)
