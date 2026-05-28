# G2 Infrastructure Health Report
## Sunday, March 22, 2026 — 08:00 UTC

> **Report Generated**: 2026-03-22T08:00:00Z (automated daily report)
> **Scope**: All 3 EKS clusters (dev/prod/tools), Coralogix observability, AWS services
> **Period**: Today (Mar 22) + Last 7 Days (Mar 15-22)

---

## Executive Summary

```
┌─────────────────────────────────────────────────────────────────────┐
│                    OVERALL STATUS: ⚠️  CAUTION                      │
│                                                                     │
│  Kubernetes:  ⚠️  tonic-worker 9d, i-04d404140bb0 approaching 80%  │
│  Coralogix:   ⚠️  ~275M errors/week (Cloudflare dominant)          │
│  Security:    ✅ No critical alerts                                 │
│  AWS Infra:   ⚠️  EBS/ElastiCache/DynamoDB alerts persist          │
│  Databases:   ✅ All 17 Metabase connections healthy                │
│  Argo/CI-CD:  ✅ Workflows completing successfully                  │
└─────────────────────────────────────────────────────────────────────┘
```

### Top Items Requiring Attention

| # | Severity | Issue | Since |
|---|----------|-------|-------|
| 1 | 🔴 CRITICAL | **EBS Low Burst Balance** | Nov 21 (120d) |
| 2 | 🔴 HIGH | **i-04d404140bb0 Memory Leak** — 77%, +3%/day, heading for OOM | Mar 19 |
| 3 | 🟠 HIGH | **tonic-worker OOMKilled** — 9 days, ~47K errors/day | Mar 13 |
| 4 | 🟠 HIGH | **ElastiCache Low Freeable Memory** | Jan 30 (51d) |
| 5 | 🟠 HIGH | **DynamoDB High Latency** | Nov 20 (122d) |

---

## Part 1: Today's Report (March 22, 2026)

### 1.1 Kubernetes Cluster Health

#### Development Cluster (`us-east-1`, 21 nodes + 8 Fargate)

```
                    DEV CLUSTER NODE UTILIZATION
    ┌──────────────────────────────────────────────────┐
    │  Node               CPU%    MEM%    Status       │
    │  ─────────────────   ────    ────    ──────       │
    │  ip-10-221-20-15     69%     59%    ⚠️ HIGH CPU  │
    │  ip-10-221-40-140    52%     83%    🔴 HIGH MEM  │
    │  ip-10-221-27-223    33%     67%    OK           │
    │  ip-10-221-58-93     23%     63%    OK           │
    │  ip-10-221-22-79     18%     45%    OK           │
    │  (16 more nodes)     1-11%   30-61% OK           │
    └──────────────────────────────────────────────────┘
```

**Failed Pods — Dev:**

| Pod | Namespace | Status | Details |
|-----|-----------|--------|---------|
| `tonic-worker-6d86b955b5-95k95` | tonic-structural | **OOMKilled** | 🔴 9 days |

#### Production Cluster (`us-east-1`, 65 nodes + 13 Fargate)

```
                    PROD CLUSTER NODE UTILIZATION
    ┌──────────────────────────────────────────────────────┐
    │  Node               CPU%    MEM%    Status           │
    │  ─────────────────   ────    ────    ──────           │
    │  ip-10-222-32-232    49%     61%    OK               │
    │  i-0384615af82d      35%     63%    OK               │
    │  i-04d404140bb0      7%      77%    ⚠️ HIGH MEM      │
    │  i-019fbe0818d7      20%     70%    OK               │
    │  i-00175cd8f087      17%     68%    OK               │
    │  (60 more nodes)     0-21%   12-65% OK               │
    └──────────────────────────────────────────────────────┘
```

**Key Concerns — Prod:**
- **Node `i-04d404140bb0`** — 77% memory (+3% again). 4th consecutive day of monotonic growth. At this rate, reaches 90%+ by midweek.
- Pattern is consistent: ~8% CPU, memory grows linearly. Classic leak profile.

### 1.2 Log Analysis — Today (Mar 22)

#### Error Logs by Application

```
                    TODAY'S ERRORS BY APPLICATION
    ┌──────────────────────────────────────────────────────┐
    │  Application            Errors      % of Total       │
    │  ─────────────────      ──────      ──────────       │
    │  Cloudflare             10,188,334   94.8%  ████████ │
    │  g2-ai                  318,443      3.0%   ██       │
    │  ue (main app)          193,228      1.8%   █        │
    │  tonic-structural       49,112       0.5%   ▌        │
    │  n8n                    78,992       0.7%   ▌        │
    │  (other)                ~73K         0.7%             │
    └──────────────────────────────────────────────────────┘
    Total today: ~10.9M errors
```

### 1.3 Security Incidents — Today

No new incidents. Ongoing AWS infrastructure alerts continue unacknowledged (EBS, DynamoDB, ElastiCache — 120+ days).

---

## Part 2: Weekly Report (March 15-22, 2026)

### 2.1 Error Volume Trends - Weekly

| Application | Weekly Errors | Daily Avg | Trend |
|-------------|--------------|-----------|-------|
| Cloudflare (combined) | 278,441,002 | 39.8M/day | Stable |
| ue (main app) | 7,021,882 | 1.0M/day | Stable |
| tonic-structural | 327,110 | 46.7K/day | 🔴 Still rising |
| g2-ai | 941,203 | 134K/day | Rising |
| n8n | 1,832,991 | 262K/day | Stable |

---

## Prioritized Recommendations

### Immediate

1. **Prod node `i-04d404140bb0` memory leak** — 4-day linear growth, will hit 90% by ~Mar 25. Identify the pod now. If a pod has no memory limit, it's the culprit. Set limits or restart the deployment.
2. **Fix tonic-worker** — 9 days, accelerating cascade.

---

**Report End** | Generated by Night's Watch | 2026-03-22T08:00Z
