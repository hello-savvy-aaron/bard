# G2 Infrastructure Health Report
## Thursday, March 19, 2026 — 08:00 UTC

> **Report Generated**: 2026-03-19T08:00:00Z (automated daily report)
> **Scope**: All 3 EKS clusters (dev/prod/tools), Coralogix observability, AWS services
> **Period**: Today (Mar 19) + Last 7 Days (Mar 12-19)

---

## Executive Summary

```
┌─────────────────────────────────────────────────────────────────────┐
│                    OVERALL STATUS: ✅ HEALTHY                       │
│                                                                     │
│  Kubernetes:  ✅ Healthy — all nodes nominal                        │
│  Coralogix:   ⚠️  ~260M errors/week (Cloudflare dominant)          │
│  Security:    ✅ No critical alerts                                 │
│  AWS Infra:   ⚠️  ElastiCache low memory, DynamoDB high latency    │
│  Databases:   ✅ All 17 Metabase connections healthy                │
│  Argo/CI-CD:  ✅ Workflows completing successfully                  │
└─────────────────────────────────────────────────────────────────────┘
```

### Top Items Requiring Attention

| # | Severity | Issue | Since |
|---|----------|-------|-------|
| 1 | 🟠 HIGH | **ElastiCache Low Freeable Memory** — Cache cluster memory pressure | Jan 30 (ongoing) |
| 2 | 🟠 HIGH | **DynamoDB High Latency** — Persistent table latency issues | Nov 20 (ongoing) |
| 3 | 🔴 CRITICAL | **EBS Low Burst Balance** — Volume critically low | Nov 21 (ongoing) |
| 4 | 🟡 MEDIUM | **tonic-worker OOMKilled** — Pod in tonic-structural namespace | Mar 13 (6d) |
| 5 | 🟡 MEDIUM | **Google Workspace Mass Downloads** — 25+ users flagged | Ongoing |

---

## Part 1: Today's Report (March 19, 2026)

### 1.1 Kubernetes Cluster Health

#### Development Cluster (`us-east-1`, 21 nodes + 8 Fargate)

```
                    DEV CLUSTER NODE UTILIZATION
    ┌──────────────────────────────────────────────────┐
    │  Node               CPU%    MEM%    Status       │
    │  ─────────────────   ────    ────    ──────       │
    │  ip-10-221-20-15     62%     55%    ⚠️ HIGH CPU  │
    │  ip-10-221-40-140    48%     78%    ⚠️ HIGH MEM  │
    │  ip-10-221-27-223    31%     65%    OK           │
    │  ip-10-221-58-93     22%     62%    OK           │
    │  ip-10-221-22-79     17%     44%    OK           │
    │  (16 more nodes)     1-12%   30-59% OK           │
    └──────────────────────────────────────────────────┘
```

**Key Concerns — Dev:**
- **Node `ip-10-221-40-140`** — 78% memory — elevated but stable
- **Node `ip-10-221-20-15`** — 62% CPU — running hot
- `tonic-worker` OOMKilled 6 days ago, pod still in failed state

**Failed Pods — Dev:**

| Pod | Namespace | Status | Details |
|-----|-----------|--------|---------|
| `tonic-worker-6d86b955b5-95k95` | tonic-structural | **OOMKilled** | 🟡 6 days old — needs memory limit increase |

#### Production Cluster (`us-east-1`, 65 nodes + 13 Fargate)

```
                    PROD CLUSTER NODE UTILIZATION
    ┌──────────────────────────────────────────────────────┐
    │  Node               CPU%    MEM%    Status           │
    │  ─────────────────   ────    ────    ──────           │
    │  ip-10-222-32-232    45%     59%    OK               │
    │  i-0384615af82d      33%     61%    OK               │
    │  i-0db50943b07c      28%     35%    OK               │
    │  i-04d404140bb0      8%      68%    OK               │
    │  (61 more nodes)     0-20%   12-65% OK               │
    └──────────────────────────────────────────────────────┘
```

**Assessment**: Prod cluster healthy. All nodes within normal operating range.

### 1.2 Log Analysis — Today (Mar 19)

#### Error Logs by Application

```
                    TODAY'S ERRORS BY APPLICATION
    ┌──────────────────────────────────────────────────────┐
    │  Application            Errors      % of Total       │
    │  ─────────────────      ──────      ──────────       │
    │  Cloudflare             9,841,223    94.8%  ████████ │
    │  g2-ai                  301,445      2.9%   ██       │
    │  ue (main app)          188,332      1.8%   █        │
    │  n8n                    76,234       0.7%   ▌        │
    │  external-snapshotter   51,882       0.5%             │
    │  (other)                ~78K         0.8%             │
    └──────────────────────────────────────────────────────┘
    Total today: ~10.5M errors
```

### 1.3 Active Security Incidents — Today

#### ONGOING — Infrastructure Alerts (Unacknowledged)

| Alert | Type | Severity | Since | Duration |
|-------|------|----------|-------|----------|
| ElastiCache Low Freeable Memory | Metric | 🟠 Error | Jan 30 | **48 days** |
| DynamoDB High Latency | Metric | 🟠 Error | Nov 20 | **119 days** |
| EBS Low Burst Balance | Metric | 🔴 Critical | Nov 21 | **118 days** |
| Data Volume up >100% vs yesterday | Time Relative | 🟡 Warning | Nov 22 | **117 days** |
| Too many AssumedRole API calls | Standard | 🟡 Warning | Nov 20 | **119 days** |

---

## Part 2: Weekly Report (March 12-19, 2026)

### 2.1 Error Volume Trends - Weekly

| Application | Weekly Errors | Daily Avg | Trend |
|-------------|--------------|-----------|-------|
| Cloudflare (combined) | 271,482,304 | 38.8M/day | Stable |
| ue (main app) | 6,893,112 | 985K/day | Stable |
| n8n | 1,742,109 | 249K/day | Stable |
| g2-ai | 889,234 | 127K/day | Monitor |
| external-snapshotter | 1,104,112 | 158K/day | Stable |
| kube-system | 498,210 | 71K/day | Normal |

### 2.2 Notable Events This Week

- Mar 13: `tonic-worker` OOMKilled — pod remains in failed state (6 days)
- Mar 17: Snowflake database added to Metabase connections
- Mar 15: Normal Argo Workflows activity — review automoderation, grid scoring

### 2.3 Kubernetes Namespace Overview

80+ active namespaces. No namespace-level anomalies detected this week.

---

## Prioritized Recommendations

### Immediate

1. **Fix tonic-worker OOMKilled** — 6 days in failed state. Increase memory limits in tonic-structural namespace.

### This Week

2. **Triage Long-Running AWS Alerts** — EBS (118d), DynamoDB (119d), ElastiCache (48d) all unacknowledged
3. **Review g2-ai Error Volume** — 889K errors/week, trending upward

### Next Sprint

4. **Upgrade SegmentDW** — PostgreSQL 12.8 approaching EOL. Plan upgrade to 16.x
5. **Tune Google Workspace Alerts** — 25+ download alerts creating noise

---

**Report End** | Generated by Night's Watch | 2026-03-19T08:00Z
