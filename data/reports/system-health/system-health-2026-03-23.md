# G2 Infrastructure Health Report
## Monday, March 23, 2026 — 08:00 UTC

> **Report Generated**: 2026-03-23T08:00:00Z (automated daily report)
> **Scope**: All 3 EKS clusters (dev/prod/tools), Coralogix observability, AWS services
> **Period**: Today (Mar 23) + Last 7 Days (Mar 16-23)

---

## Executive Summary

```
┌─────────────────────────────────────────────────────────────────────┐
│                    OVERALL STATUS: ⚠️  CAUTION                      │
│                                                                     │
│  Kubernetes:  ⚠️  i-04d404140bb0 at 80%, tonic-worker 10d OOMKill  │
│  Coralogix:   ⚠️  ~278M errors/week (Cloudflare dominant)          │
│  Security:    ⚠️  IAM Assume Role Policy Updated detected          │
│  AWS Infra:   ⚠️  EBS/ElastiCache/DynamoDB alerts persist          │
│  Databases:   ✅ All 17 Metabase connections healthy                │
│  Argo/CI-CD:  ✅ Workflows completing successfully                  │
└─────────────────────────────────────────────────────────────────────┘
```

### Top Items Requiring Attention

| # | Severity | Issue | Since |
|---|----------|-------|-------|
| 1 | 🔴 CRITICAL | **EBS Low Burst Balance** | Nov 21 (121d) |
| 2 | 🔴 HIGH | **i-04d404140bb0 Memory Leak** — 80%, +3%/day | Mar 19 |
| 3 | 🟠 HIGH | **IAM Assume Role Policy Updated** — policy modification detected | Today |
| 4 | 🟠 HIGH | **tonic-worker OOMKilled** — 10 days unresolved | Mar 13 |
| 5 | 🟠 HIGH | **ElastiCache / DynamoDB** — persistent unacknowledged | Ongoing |

---

## Part 1: Today's Report (March 23, 2026)

### 1.1 Kubernetes Cluster Health

#### Development Cluster (`us-east-1`, 21 nodes + 8 Fargate)

```
                    DEV CLUSTER NODE UTILIZATION
    ┌──────────────────────────────────────────────────┐
    │  Node               CPU%    MEM%    Status       │
    │  ─────────────────   ────    ────    ──────       │
    │  ip-10-221-20-15     71%     60%    ⚠️ HIGH CPU  │
    │  ip-10-221-40-140    54%     84%    🔴 HIGH MEM  │
    │  ip-10-221-27-223    35%     68%    OK           │
    │  ip-10-221-58-93     24%     64%    OK           │
    │  ip-10-221-22-79     19%     46%    OK           │
    │  (16 more nodes)     1-12%   31-63% OK           │
    └──────────────────────────────────────────────────┘
```

**Failed Pods — Dev:**

| Pod | Namespace | Status | Details |
|-----|-----------|--------|---------|
| `tonic-worker-6d86b955b5-95k95` | tonic-structural | **OOMKilled** | 🔴 10 days — still no remediation |

#### Production Cluster (`us-east-1`, 65 nodes + 13 Fargate)

```
                    PROD CLUSTER NODE UTILIZATION
    ┌──────────────────────────────────────────────────────┐
    │  Node               CPU%    MEM%    Status           │
    │  ─────────────────   ────    ────    ──────           │
    │  ip-10-222-32-232    49%     61%    OK               │
    │  i-0384615af82d      36%     63%    OK               │
    │  i-04d404140bb0      7%      80%    ⚠️ HIGH MEM      │
    │  i-019fbe0818d7      20%     71%    ⚠️ HIGH MEM      │
    │  i-00175cd8f087      18%     70%    OK               │
    │  (60 more nodes)     0-21%   12-65% OK               │
    └──────────────────────────────────────────────────────┘
```

**Key Concerns — Prod:**
- **Node `i-04d404140bb0`** — 80% memory, 5th consecutive day of growth. Now definitively in HIGH territory. At current +3%/day rate, will reach 90% by Wed Mar 25.
- **Node `i-019fbe0818d7`** — appeared at 71% today, elevated but not yet trending.

### 1.2 Log Analysis — Today (Mar 23)

#### Error Logs by Application

```
                    TODAY'S ERRORS BY APPLICATION
    ┌──────────────────────────────────────────────────────┐
    │  Application            Errors      % of Total       │
    │  ─────────────────      ──────      ──────────       │
    │  Cloudflare             10,301,882   94.8%  ████████ │
    │  g2-ai                  334,221      3.1%   ██       │
    │  ue (main app)          198,334      1.8%   █        │
    │  tonic-structural       51,448       0.5%   ▌        │
    │  n8n                    82,331       0.8%   ▌        │
    │  (other)                ~77K         0.7%             │
    └──────────────────────────────────────────────────────┘
    Total today: ~11.0M errors
```

### 1.3 Active Security Incidents — Today

#### NEW — IAM Policy Change Detected

| Incident | Alert | Details | Created |
|----------|-------|---------|---------|
| `ad57236d...` | **AWS IAM Assume Role Policy Updated** | IAM policy modification detected — review required | Mar 23 |

> **Assessment**: IAM policy changes should be reviewed against expected Terraform/deployment activity. Check CloudTrail for the specific principal that made this change and validate it was authorized.

#### ONGOING — Infrastructure Alerts (Unacknowledged)

| Alert | Severity | Since | Duration |
|-------|----------|-------|----------|
| ElastiCache Low Freeable Memory | 🟠 Error | Jan 30 | **52 days** |
| DynamoDB High Latency | 🟠 Error | Nov 20 | **122 days** |
| EBS Low Burst Balance | 🔴 Critical | Nov 21 | **121 days** |

---

## Part 2: Weekly Report (March 16-23, 2026)

### 2.1 Error Volume Trends - Weekly

| Application | Weekly Errors | Daily Avg | Trend |
|-------------|--------------|-----------|-------|
| Cloudflare (combined) | 279,887,004 | 40.0M/day | Stable |
| ue (main app) | 7,118,443 | 1.0M/day | Stable |
| tonic-structural | 344,221 | 49.2K/day | 🔴 Accelerating |
| g2-ai | 968,113 | 138K/day | Rising |
| n8n | 1,844,221 | 263K/day | Stable |

### 2.2 Notable Events This Week

- **Ongoing**: `i-04d404140bb0` — memory growing +3%/day since Mar 19. Now 80%.
- **Mar 23**: IAM Assume Role Policy Updated — investigate.
- **Ongoing**: tonic-worker still OOMKilled (10 days). Errors escalating to ~50K/day.

---

## Prioritized Recommendations

### Immediate

1. **Review IAM policy change** — `ad57236d` alert. Cross-reference with CloudTrail. Was this an expected Terraform apply?
2. **Prod node `i-04d404140bb0`** — Now at 80%. Identify the leaking pod. At +3%/day will hit 90% by Wednesday.

### This Week

3. **Fix tonic-worker** — 10 days OOMKilled, ~50K errors/day.

---

**Report End** | Generated by Night's Watch | 2026-03-23T08:00Z
