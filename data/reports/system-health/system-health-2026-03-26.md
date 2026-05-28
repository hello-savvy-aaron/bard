# G2 Infrastructure Health Report
## Thursday, March 26, 2026 — 08:00 UTC

> **Report Generated**: 2026-03-26T08:00:00Z (automated daily report)
> **Scope**: All 3 EKS clusters (dev/prod/tools), Coralogix observability, AWS services
> **Period**: Today (Mar 26) + Last 7 Days (Mar 19-26)

---

## Executive Summary

```
┌─────────────────────────────────────────────────────────────────────┐
│                    OVERALL STATUS: 🔴 CRITICAL                      │
│                                                                     │
│  Kubernetes:  🔴 i-04d404140bb0 at 93% — OOM imminent             │
│  Coralogix:   ⚠️  ~285M errors/week (Cloudflare dominant)          │
│  Security:    🔴 GuardDuty CRITICAL (Sev 9) at 23:06 UTC          │
│  AWS Infra:   ⚠️  EBS/ElastiCache/DynamoDB alerts persist          │
│  Databases:   ✅ All 17 Metabase connections healthy                │
│  Argo/CI-CD:  ✅ Workflows completing successfully                  │
└─────────────────────────────────────────────────────────────────────┘
```

### Top Items Requiring Attention

| # | Severity | Issue | Since |
|---|----------|-------|-------|
| 1 | 🔴 CRITICAL | **GuardDuty Critical Alert** — Severity 9 finding, unacknowledged | Tonight 23:06 UTC |
| 2 | 🔴 CRITICAL | **EBS Low Burst Balance** | Nov 21 (124d) |
| 3 | 🔴 CRITICAL | **i-04d404140bb0** — 93% memory, OOM kill imminent | Mar 19 (8d) |
| 4 | 🔴 HIGH | **i-0b2afbb30dbed1772** — 100% dev node, actively swapping | Mar 24 |
| 5 | 🟠 HIGH | **tonic-worker OOMKilled** — 13 days | Mar 13 |

---

## Part 1: Today's Report (March 26, 2026)

### 1.1 Kubernetes Cluster Health

#### Development Cluster (`us-east-1`, 22 nodes + 9 Fargate)

```
                    DEV CLUSTER NODE UTILIZATION
    ┌──────────────────────────────────────────────────────┐
    │  Node               CPU%    MEM%    Status           │
    │  ─────────────────   ────    ────    ──────           │
    │  ip-10-221-20-15     73%     62%    ⚠️ HIGH CPU      │
    │  ip-10-221-40-140    57%     85%    🔴 HIGH MEM      │
    │  i-0b2afbb30dbed1772  8%    100%    🔴 MEM FULL      │
    │  ip-10-221-27-223    35%     68%    OK               │
    │  ip-10-221-58-93     25%     65%    OK               │
    │  (17 more nodes)     1-12%   31-63% OK               │
    └──────────────────────────────────────────────────────┘
```

**Key Concerns — Dev:**
- `i-0b2afbb30dbed1772` — day 2 at 100%. Swap: 121MB in use. `data-pipelines` restarted 3 times total, likely due to OOM pressure.
- `personalization-service` still consuming ~897MB on 4GB node.

**Failed/Problem Pods — Dev:**

| Pod | Namespace | Status | Details |
|-----|-----------|--------|---------|
| `tonic-worker-6d86b955b5-95k95` | tonic-structural | **OOMKilled** | 🔴 13 days |
| `data-pipelines-deployment-86ddf4488c-blgwr` | data-pipelines | Running | 3 restarts — likely OOM pressure |

#### Production Cluster (`us-east-1`, 67 nodes + 14 Fargate)

```
                    PROD CLUSTER NODE UTILIZATION
    ┌──────────────────────────────────────────────────────┐
    │  Node               CPU%    MEM%    Status           │
    │  ─────────────────   ────    ────    ──────           │
    │  ip-10-222-32-232    50%     62%    ⚠️ HIGH CPU      │
    │  i-0384615af82d      36%     63%    OK               │
    │  i-04d404140bb0      6%      93%    🔴 MEM CRITICAL  │
    │  i-019fbe0818d7      21%     74%    ⚠️ HIGH MEM      │
    │  i-00175cd8f087      19%     73%    ⚠️ HIGH MEM      │
    │  i-0ff6f6adcf40      22%     75%    ⚠️ HIGH MEM      │
    │  i-012beab2eec1      5%      79%    ⚠️ HIGH MEM      │
    │  (60 more nodes)     0-21%   12-65% OK               │
    └──────────────────────────────────────────────────────┘
```

**Key Concerns — Prod:**
- **Node `i-04d404140bb0`** — 93% memory. **OOM kill risk is TODAY.** Node has CPU at 6% — purely memory-driven. Karpenter cannot consolidate due to PDB constraints.
- Four additional nodes showing HIGH memory (73-79%) — the problem is spreading.
- `i-012beab2eec1` new entrant at 79% with ZRAM pressure warnings.

**Production Events of Note:**
- Multiple `DisruptionBlocked` Karpenter events — cannot consolidate due to PDB constraints and `do-not-disrupt` annotations on several pods.

### 1.2 Log Analysis — Today (Mar 26)

#### Error Logs by Application

```
                    TODAY'S ERRORS BY APPLICATION
    ┌──────────────────────────────────────────────────────┐
    │  Application            Errors      % of Total       │
    │  ─────────────────      ──────      ──────────       │
    │  Cloudflare             10,498,772   95.0%  ████████ │
    │  g2-ai                  362,114      3.3%   ██       │
    │  ue (main app)          200,441      1.8%   █        │
    │  tonic-structural       55,882       0.5%   ▌        │
    │  n8n                    86,112       0.8%   ▌        │
    │  (other)                ~82K         0.7%             │
    └──────────────────────────────────────────────────────┘
    Total today: ~11.3M errors
```

### 1.3 Active Security Incidents — Today

#### 🔴 NEW CRITICAL — GuardDuty Severity 9

| Incident | Alert | Severity | Created | Status |
|----------|-------|----------|---------|--------|
| `f56fef25...` | **Amazon GuardDuty Critical Severity Alert** | 🔴 9/10 | **Mar 26 23:06 UTC** | **Unacknowledged** |

> **Finding ID**: `c8ce963201f7cee40a059425ba0f5810`  
> **This requires immediate attention.** A GuardDuty severity 9 is the highest tier before 10. Possible finding types at this severity include: cryptocurrency mining, credentials exfiltration, or active data exfiltration. Do not wait until morning — investigate tonight.

#### ONGOING

| Incident | Since | Days Unreviewed |
|----------|-------|-----------------|
| S3 Versioning Disabled (g2-data-sci-storage) | Mar 25 | 1 day |
| IAM Assume Role Policy Updated | Mar 23 | 3 days |

---

## Part 2: Weekly Report (March 19-26, 2026)

### 2.1 Error Volume Trends - Weekly

| Application | Weekly Errors | Daily Avg | Trend |
|-------------|--------------|-----------|-------|
| Cloudflare (combined) | 284,802,114 | 40.7M/day | Stable |
| ue (main app) | 7,212,334 | 1.0M/day | Stable |
| tonic-structural | 393,448 | 56.2K/day | 🔴 Still rising |
| g2-ai | 991,432 | 141K/day | Stable high |

---

## Prioritized Recommendations

### Immediate (NOW)

1. **🔴 Investigate GuardDuty Sev-9** — Finding `c8ce963201f7cee40a059425ba0f5810`. This is not a drill. Pull the full finding in AWS console immediately.
2. **🔴 Prod node `i-04d404140bb0`** — 93% memory. Cordon the node NOW (`kubectl cordon`), identify the leaking pod, restart it. Do not wait for morning.

### Today

3. **Review S3 versioning change** — Day 2. Was this authorized?
4. **Review IAM policy change** — Day 4. Still unreviewed.
5. **Dev `i-0b2afbb30dbed1772`** — Request larger instance type for this workload (personalization-service needs >1GB). c6a.large is not viable.

### This Week

6. **Fix tonic-worker** — 13 days OOMKilled, ~56K errors/day.

---

**Report End** | Generated by Night's Watch | 2026-03-26T08:00Z
