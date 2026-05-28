# Parsing Rules Analysis

**Summary:** 20 rules, grouped by category

---

## 🔒 Security Rules (12 rules — the bulk of your setup)

These are mostly Coralogix-managed security extension rules. All enabled except two.

| # | Name | Application | Purpose |
|---|------|-------------|---------|
| 1 | Okta New Value Alert Rule | okta | Extracts actor + country from Okta audit logs for correlation |
| 7 | Data Normalization - Okta | okta | Multi-subgroup: normalizes email, event name, result, IP, username, user agent, adds cx_security source |
| 6 | Google Workspace New Value Alert | google | Extracts actor email + region for geo-tracking |
| 8 | Coralogix Alerts | — | Parses raw_log JSON into text.log_text |
| 9 | Alert Metalabels Parsing | — | Extracts 8 metadata fields (extension_pack, source, service, provider, type, MITRE tactic/technique, severity) |
| 10 | AWS CloudTrail - max fields - stringifying | coralogix-cloudtrail | Stringifies 11 complex array/object fields to prevent mapping explosions |
| 11 | AWS CloudTrail - AMI Made Public | coralogix-cloudtrail | Injects ami_made_public: true flag |
| 12 | DNS Records Parsing Rule | coralogix-cloudtrail | Extracts CREATE/DELETE/UPSERT DNS record types |
| 13 | Extraction Rule for Valuetoadd RDS | coralogix-cloudtrail | Extracts ValuesToAdd from RDS parameter changes |
| 14 | Db Snapshot Made Public | coralogix-cloudtrail | Injects db_snapshot_made_public: true |
| 15 | AWS Correlation Extraction Rule | coralogix-cloudtrail | Extracts policy name, ARN, and access key for cross-event correlation |
| 5 | Policy Extract to Metadata | coralogix-cloudtrail | IAM policy name extraction |
| 2 | Amazon EBS - EBS Snapshot Made Public | coralogix-cloudtrail | Injects snapshot_made_public: true |
| 3 | Amazon S3 Bucket Policy Made Public | coralogix-cloudtrail | Injects bucket_made_public: true |
| 16 | Cloudflare rules | cloudflare | Timestamp override + severity mapping from EdgeResponseStatus |

---

## 🏗️ Custom Application Rules (3 rules)

| # | Name | Application | Purpose |
|---|------|-------------|---------|
| — | buyer-intent-api Sidekiq WARN log parser | buyer-intent-api | Sophisticated: parses foreman prefix + JSON payload, then extracts 7 fields (error_class, error_message, worker_class, job_class, jid, queue, retry_count) |
| 4 | Tonic Structural .NET Error Parsing (Stack Trace) | tonic-structural | Two subgroups: (1) extracts .NET error header fields + worker ID, (2) tags stack frame lines and inner exception markers |

---

## ⚙️ Disabled Rules (2 rules)

| # | Name | Status | Notes |
|---|------|--------|-------|
| 17 | Rule group to block certain messages | ❌ Disabled | Cloudflare block-all rule — potentially dangerous if re-enabled |
| 18 | Remove mapping exceptions group | ❌ Disabled | GitHub requestParameters mapping fix + stringification |

---

## 📌 Special Rules

| # | Name | Notes |
|---|------|-------|
| 1 | Quota | No subgroups/details returned — likely a system/placeholder rule |

---

## Multi-Line Log Correlation — Direct Answer

Coralogix parsing rules **cannot** solve multi-line log correlation. Here's why:

### What Parsing Rules CAN do:

- Transform/extract fields within a single log entry after ingestion
- Parse structured content out of unstructured text
- Add metadata fields
- Block or allow log entries
- Stringify complex objects

### What Parsing Rules CANNOT do:

- Combine multiple log lines into one — each log entry is processed independently
- Correlate logs across time — no stateful processing
- Detect that line 2 "belongs to" line 1 (e.g., stack traces split across entries)

### Your Tonic rule is a partial workaround

The "Tonic Structural .NET Error Parsing (Stack Trace)" rule (order 4) shows you've already encountered this — it tags `stack_frame` and `inner_exception_marker` fields on individual lines, but they're still separate log entries. To actually view them together, you'd use Coralogix's **Unified Stack Trace** feature in the UI, which correlates them post-ingestion via those tagged fields.

### Actual solutions for multi-line log correlation:

1. **At the agent/shipper level** — Fix it before logs reach Coralogix:
   - **Fluent Bit:** Use the multiline filter with regex patterns to merge lines before shipping
   - **OpenTelemetry Collector:** `transform` processor or `groupbyattrs`
   - **Filebeat:** multiline configuration
2. **Coralogix Unified Stack Trace** — For stack traces specifically: tag lines with parsing rules (like Tonic does), then the UI stitches them together visually
3. **Coralogix Correlation Alerts** — Correlate events across log entries using shared fields (like `jid`, `request_id`, `trace_id`) in alert logic — not merging logs, but detecting patterns across them

> **TL;DR:** Multi-line log merging must happen at the collection/shipping layer (Fluent Bit, OTel, Filebeat). Parsing rules transform individual entries — they don't merge them. Your Tonic rule is the closest thing you have, and it's using the "tag + UI correlation" pattern rather than true merging.
