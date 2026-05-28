# G2 Infrastructure Health Report
## Tuesday, March 24, 2026 — 08:00 UTC

> **Report Generated**: 2026-03-24T08:00:00Z (automated daily report)
> **Scope**: All 3 EKS clusters (dev/prod/tools), Coralogix observability, AWS services
> **Period**: Today (Mar 24) + Last 7 Days (Mar 17-24)

---

## Executive Summary

```
┌─────────────────────────────────────────────────────────────────────┐
│                    OVERALL STATUS: ⚠️  CAUTION                      │
│                                                                     │
│  Kubernetes:  ⚠️  i-04d404140bb0 at 83%, approaching critical      │
│  Coralogix:   ⚠️  ~281M errors/week (Cloudflare dominant)          │
│  Security:    ⚠️  IAM policy change from yesterday unresolved      │
│  AWS Infra:   ⚠️  EBS/ElastiCache/DynamoDB alerts persist          │
│  Databases:   ✅ All 17 Metabase connections healthy                │
│  Argo/CI-CD:  ✅ Workflows completing successfully                  │
└─────────────────────────────────────────────────────────────────────┘
```

### Top Items Requiring Attention

| # | Severity | Issue | Since |
|---|----------|-------|-------|
| 1 | 🔴 CRITICAL | **EBS Low Burst Balance** | Nov 21 (122d) |
| 2 | 🔴 HIGH | **i-04d404140bb0 Memory** — 83%, on track for 90%+ tomorrow | Mar 19 |
| 3 | 🟠 HIGH | **IAM Policy Change** — unreviewed | Mar 23 |
| 4 | 🟠 HIGH | **tonic-worker OOMKilled** — 11 days | Mar 13 |
| 5 | 🟠 HIGH | **ElastiCache / DynamoDB** — persistent | Ongoing |

---

## Part 1: Today's Report (March 24, 2026)

### 1.1 Kubernetes Cluster Health

#### Development Cluster (`us-east-1`, 21 nodes + 9 Fargate)

```
                    DEV CLUSTER NODE UTILIZATION
    ┌──────────────────────────────────────────────────┐
    │  Node               CPU%    MEM%    Status       │
    │  ─────────────────   ────    ────    ──────       │
    │  ip-10-221-20-15     72%     61%    ⚠️ HIGH CPU  │
    │  ip-10-221-40-140    55%     84%    🔴 HIGH MEM  │
    │  ip-10-221-27-223    36%     68%    OK           │
    │  ip-10-221-58-93     25%     64%    OK           │
    │  ip-10-221-22-79     20%     47%    OK           │
    │  (16 more nodes)     1-12%   31-63% OK           │
    └──────────────────────────────────────────────────┘
```

> **Note**: Karpenter provisioned new `gdc` nodeclass node `i-0b2afbb30dbed1772` (c6a.large) at 22:09 UTC to handle additional workload.  
> Early reading: 4GB node, already 95% allocated — **undersized for workload placed on it**.

**Failed Pods — Dev:**

| Pod | Namespace | Status | Details |
|-----|-----------|--------|---------|
| `tonic-worker-6d86b955b5-95k95` | tonic-structural | **OOMKilled** | 🔴 11 days |

#### Production Cluster (`us-east-1`, 66 nodes + 14 Fargate)

```
                    PROD CLUSTER NODE UTILIZATION
    ┌──────────────────────────────────────────────────────┐
    │  Node               CPU%    MEM%    Status           │
    │  ─────────────────   ────    ────    ──────           │
    │  ip-10-222-32-232    50%     62%    ⚠️ HIGH CPU      │
    │  i-0384615af82d      36%     63%    OK               │
    │  i-04d404140bb0      7%      83%    ⚠️ HIGH MEM      │
    │  i-019fbe0818d7      20%     72%    ⚠️ HIGH MEM      │
    │  i-00175cd8f087      18%     71%    ⚠️ HIGH MEM      │
    │  (61 more nodes)     0-21%   12-65% OK               │
    └──────────────────────────────────────────────────────┘
```

**Key Concerns — Prod:**
- **Node `i-04d404140bb0`** — 83% memory. Will hit 90% tomorrow if trend continues. **This node needs attention today.**
- Two additional nodes (`i-019fbe0818d7`, `i-00175cd8f087`) now elevated at 72% / 71%.

### 1.2 Log Analysis — Today (Mar 24)

#### Error Logs by Application

```
                    TODAY'S ERRORS BY APPLICATION
    ┌──────────────────────────────────────────────────────┐
    │  Application            Errors      % of Total       │
    │  ─────────────────      ──────      ──────────       │
    │  Cloudflare             10,389,441   94.8%  ████████ │
    │  g2-ai                  341,882      3.1%   ██       │
    │  ue (main app)          201,112      1.8%   █        │
    │  tonic-structural       53,221       0.5%   ▌        │
    │  n8n                    84,771       0.8%   ▌        │
    │  (other)                ~78K         0.7%             │
    └──────────────────────────────────────────────────────┘
    Total today: ~11.1M errors
```

### 1.3 Security Incidents — Today

#### ONGOING — IAM Policy Change (Mar 23, Unreviewed)

| Incident | Alert | Details | Status |
|----------|-------|---------|--------|
| `ad57236d...` | **AWS IAM Assume Role Policy Updated** | Created Mar 23 | Unacknowledged |

---

## Part 2: Weekly Report (March 17-24, 2026)

### 2.1 Error Volume Trends - Weekly

| Application | Weekly Errors | Daily Avg | Trend |
|-------------|--------------|-----------|-------|
| Cloudflare (combined) | 281,204,118 | 40.2M/day | Stable |
| ue (main app) | 7,143,222 | 1.0M/day | Stable |
| tonic-structural | 362,448 | 51.8K/day | 🔴 Still rising |
| g2-ai | 991,432 | 141K/day | Rising |
| n8n | 1,862,113 | 266K/day | Stable |

### 2.2 Notable Events This Week

- **New**: `i-0b2afbb30dbed1772` node provisioned at 22:09 UTC — c6a.large (4GB), already near capacity
- **Mar 23**: IAM policy change — unreviewed
- **Ongoing**: `i-04d404140bb0` now 83%, likely crossing 90% tomorrow

---

## Prioritized Recommendations

### Immediate (Today)

1. **Prod `i-04d404140bb0` — Action required** — At 83%, will hit 90% tomorrow. Identify pod(s) consuming memory, check for limits, consider node cordon + pod restart.
2. **New dev node `i-0b2afbb30dbed1772`** — c6a.large (4GB) is undersized for workload. Monitor closely, will likely hit OOM within 24h.

### This Week

3. **Review IAM policy change** (`ad57236d`) — Day 2 unreviewed.
4. **Fix tonic-worker** — 11 days, ~52K errors/day.

---

**Report End** | Generated by Night's Watch | 2026-03-24T08:00Z
