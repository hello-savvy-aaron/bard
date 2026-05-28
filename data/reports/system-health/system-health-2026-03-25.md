# G2 Infrastructure Health Report
## Wednesday, March 25, 2026 — 08:00 UTC

> **Report Generated**: 2026-03-25T08:00:00Z (automated daily report)
> **Scope**: All 3 EKS clusters (dev/prod/tools), Coralogix observability, AWS services
> **Period**: Today (Mar 25) + Last 7 Days (Mar 18-25)

---

## Executive Summary

```
┌─────────────────────────────────────────────────────────────────────┐
│                    OVERALL STATUS: ⚠️  CAUTION                      │
│                                                                     │
│  Kubernetes:  🔴 i-04d404140bb0 at 89%, i-0b2afbb30 at 100%        │
│  Coralogix:   ⚠️  ~283M errors/week (Cloudflare dominant)          │
│  Security:    🔴 S3 versioning disabled on data-sci bucket         │
│  AWS Infra:   ⚠️  EBS/ElastiCache/DynamoDB alerts persist          │
│  Databases:   ✅ All 17 Metabase connections healthy                │
│  Argo/CI-CD:  ✅ Workflows completing successfully                  │
└─────────────────────────────────────────────────────────────────────┘
```

### Top Items Requiring Attention

| # | Severity | Issue | Since |
|---|----------|-------|-------|
| 1 | 🔴 CRITICAL | **EBS Low Burst Balance** | Nov 21 (123d) |
| 2 | 🔴 CRITICAL | **i-04d404140bb0 Memory** — 89%, 1-2% from OOM trigger | Mar 19 (7d) |
| 3 | 🔴 CRITICAL | **i-0b2afbb30dbed1772** — 100% dev node, OOM risk | Mar 24 |
| 4 | 🔴 HIGH | **S3 Versioning Disabled** — terraform_role on g2-data-sci-storage | Today |
| 5 | 🟠 HIGH | **tonic-worker OOMKilled** — 12 days | Mar 13 |

---

## Part 1: Today's Report (March 25, 2026)

### 1.1 Kubernetes Cluster Health

#### Development Cluster (`us-east-1`, 22 nodes + 9 Fargate)

```
                    DEV CLUSTER NODE UTILIZATION
    ┌──────────────────────────────────────────────────────┐
    │  Node               CPU%    MEM%    Status           │
    │  ─────────────────   ────    ────    ──────           │
    │  ip-10-221-20-15     73%     61%    ⚠️ HIGH CPU      │
    │  ip-10-221-40-140    56%     85%    🔴 HIGH MEM      │
    │  i-0b2afbb30dbed1772  8%    100%    🔴 MEM FULL      │
    │  ip-10-221-27-223    35%     68%    OK               │
    │  ip-10-221-58-93     24%     64%    OK               │
    │  (17 more nodes)     1-12%   30-63% OK               │
    └──────────────────────────────────────────────────────┘
```

**Key Concerns — Dev:**
- **Node `i-0b2afbb30dbed1772`** — 100% memory on day 1 of operation. c6a.large (4GB) is severely undersized. `personalization-service` using ~897MB alone on a 4GB node. Node is actively swapping (121MB SWAP in use).
- ZRAM on kubelet showing major page faults: 11.7M+ — the node is under severe memory pressure.

**Failed Pods — Dev:**

| Pod | Namespace | Status | Details |
|-----|-----------|--------|---------|
| `tonic-worker-6d86b955b5-95k95` | tonic-structural | **OOMKilled** | 🔴 12 days |

#### Production Cluster (`us-east-1`, 66 nodes + 14 Fargate)

```
                    PROD CLUSTER NODE UTILIZATION
    ┌──────────────────────────────────────────────────────┐
    │  Node               CPU%    MEM%    Status           │
    │  ─────────────────   ────    ────    ──────           │
    │  ip-10-222-32-232    50%     62%    ⚠️ HIGH CPU      │
    │  i-0384615af82d      36%     63%    OK               │
    │  i-04d404140bb0      7%      89%    🔴 MEM CRITICAL  │
    │  i-019fbe0818d7      21%     73%    ⚠️ HIGH MEM      │
    │  i-00175cd8f087      19%     73%    ⚠️ HIGH MEM      │
    │  i-0ff6f6adcf40      21%     71%    ⚠️ HIGH MEM      │
    │  (60 more nodes)     0-21%   12-66% OK               │
    └──────────────────────────────────────────────────────┘
```

**Key Concerns — Prod:**
- **Node `i-04d404140bb0`** — 89% memory. ONE more cycle (tomorrow) will push this to 92%+. **OOM kill risk is imminent.**
- Three additional nodes (`i-019fbe0818d7`, `i-00175cd8f087`, `i-0ff6f6adcf40`) all elevated at 71-73%.
- Memory pressure is spreading — likely the same pod (or pod family) being scheduled across nodes.

### 1.2 Log Analysis — Today (Mar 25)

#### Error Logs by Application

```
                    TODAY'S ERRORS BY APPLICATION
    ┌──────────────────────────────────────────────────────┐
    │  Application            Errors      % of Total       │
    │  ─────────────────      ──────      ──────────       │
    │  Cloudflare             10,422,113   94.7%  ████████ │
    │  g2-ai                  348,221      3.2%   ██       │
    │  ue (main app)          203,881      1.9%   █        │
    │  tonic-structural       54,882       0.5%   ▌        │
    │  n8n                    85,334       0.8%   ▌        │
    │  (other)                ~80K         0.7%             │
    └──────────────────────────────────────────────────────┘
    Total today: ~11.2M errors
```

### 1.3 Active Security Incidents — Today

#### NEW — S3 Versioning Disabled

| Incident | Alert | Details | Created |
|----------|-------|---------|---------|
| `c750ed60...` | **S3 Versioning Discovery → Disable/Deletion** | Bucket: `g2-data-sci-storage`, User: `terraform_role` | Mar 25 |

> **Assessment**: Versioning was disabled on a **data science storage bucket** by `terraform_role`. This could be an authorized Terraform change (cost reduction) or a misconfiguration. Critical to verify:
> - Was this part of a planned Terraform apply? Check IaC PRs.
> - If unintended, re-enable versioning immediately — data recovery window is closing.

#### ONGOING

| Incident | Alert | Since |
|----------|-------|-------|
| `ad57236d...` | **AWS IAM Assume Role Policy Updated** | Mar 23 (day 3, unreviewed) |

---

## Part 2: Weekly Report (March 18-25, 2026)

### 2.1 Error Volume Trends - Weekly

| Application | Weekly Errors | Daily Avg | Trend |
|-------------|--------------|-----------|-------|
| Cloudflare (combined) | 283,019,334 | 40.4M/day | Stable |
| ue (main app) | 7,192,334 | 1.0M/day | Stable |
| tonic-structural | 381,110 | 54.4K/day | 🔴 Still rising |
| g2-ai | 991,432 | 141K/day | Stable high |

---

## Prioritized Recommendations

### Immediate (Today)

1. **S3 versioning re-enable check** — Validate `c750ed60` alert. If `terraform_role` disable was unplanned, re-enable versioning on `g2-data-sci-storage` now.
2. **Prod `i-04d404140bb0` URGENT** — 89%, one more day hits 92%+. Find and fix the pod. Cordon node now as precaution.
3. **Dev `i-0b2afbb30dbed1772`** — 100% memory, swapping. `personalization-service` using ~897MB on 4GB node. Request larger node or add memory limit.

### This Week

4. **Review IAM policy change** — Day 3 unreviewed (`ad57236d`).
5. **Fix tonic-worker** — 12 days OOMKilled, ~55K errors/day.

---

**Report End** | Generated by Night's Watch | 2026-03-25T08:00Z
