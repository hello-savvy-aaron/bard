# G2 Infrastructure Health Report
## Saturday, March 21, 2026 — 08:00 UTC

> **Report Generated**: 2026-03-21T08:00:00Z (automated daily report)
> **Scope**: All 3 EKS clusters (dev/prod/tools), Coralogix observability, AWS services
> **Period**: Today (Mar 21) + Last 7 Days (Mar 14-21)

---

## Executive Summary

```
┌─────────────────────────────────────────────────────────────────────┐
│                    OVERALL STATUS: ⚠️  CAUTION                      │
│                                                                     │
│  Kubernetes:  ⚠️  tonic-worker 8d OOMKilled, prod node i-04d trending │
│  Coralogix:   ⚠️  ~272M errors/week (Cloudflare dominant)          │
│  Security:    ✅ No critical alerts                                 │
│  AWS Infra:   ⚠️  EBS/ElastiCache/DynamoDB persistent alerts       │
│  Databases:   ✅ All 17 Metabase connections healthy                │
│  Argo/CI-CD:  ✅ Workflows completing successfully                  │
└─────────────────────────────────────────────────────────────────────┘
```

### Top Items Requiring Attention

| # | Severity | Issue | Since |
|---|----------|-------|-------|
| 1 | 🔴 CRITICAL | **EBS Low Burst Balance** | Nov 21 (119d) |
| 2 | 🟠 HIGH | **tonic-worker OOMKilled** — 8 days, no fix, errors accelerating | Mar 13 |
| 3 | 🟠 HIGH | **i-04d404140bb0 Memory Trend** — 68% → 71% → 74%, low CPU | Mar 19 |
| 4 | 🟠 HIGH | **ElastiCache Low Freeable Memory** | Jan 30 (50d) |
| 5 | 🟠 HIGH | **DynamoDB High Latency** | Nov 20 (121d) |

---

## Part 1: Today's Report (March 21, 2026)

### 1.1 Kubernetes Cluster Health

#### Development Cluster (`us-east-1`, 21 nodes + 8 Fargate)

```
                    DEV CLUSTER NODE UTILIZATION
    ┌──────────────────────────────────────────────────┐
    │  Node               CPU%    MEM%    Status       │
    │  ─────────────────   ────    ────    ──────       │
    │  ip-10-221-20-15     68%     58%    ⚠️ HIGH CPU  │
    │  ip-10-221-40-140    53%     83%    🔴 HIGH MEM  │
    │  ip-10-221-27-223    34%     68%    OK           │
    │  ip-10-221-58-93     25%     64%    OK           │
    │  ip-10-221-22-79     20%     47%    OK           │
    │  (16 more nodes)     1-12%   31-62% OK           │
    └──────────────────────────────────────────────────┘
```

**Failed Pods — Dev:**

| Pod | Namespace | Status | Details |
|-----|-----------|--------|---------|
| `tonic-worker-6d86b955b5-95k95` | tonic-structural | **OOMKilled** | 🔴 8 days — critical, generating 45K+ errors/day |

#### Production Cluster (`us-east-1`, 65 nodes + 13 Fargate)

```
                    PROD CLUSTER NODE UTILIZATION
    ┌──────────────────────────────────────────────────────┐
    │  Node               CPU%    MEM%    Status           │
    │  ─────────────────   ────    ────    ──────           │
    │  ip-10-222-32-232    48%     60%    OK               │
    │  i-0384615af82d      35%     62%    OK               │
    │  i-04d404140bb0      8%      74%    ⚠️ HIGH MEM      │
    │  i-019fbe0818d7      19%     70%    OK               │
    │  (61 more nodes)     0-21%   12-66% OK               │
    └──────────────────────────────────────────────────────┘
```

**Key Concerns — Prod:**
- **Node `i-04d404140bb0`** — 74% memory. 3rd consecutive day of growth (+3%/day). CPU remains low (8%) — **strong indicator of memory leak**, not traffic-driven.

### 1.2 Log Analysis — Today (Mar 21)

#### Error Logs by Application

```
                    TODAY'S ERRORS BY APPLICATION
    ┌──────────────────────────────────────────────────────┐
    │  Application            Errors      % of Total       │
    │  ─────────────────      ──────      ──────────       │
    │  Cloudflare             10,244,773   94.7%  ████████ │
    │  g2-ai                  328,112      3.0%   ██       │
    │  ue (main app)          196,443      1.8%   █        │
    │  tonic-structural       47,338       0.4%   ▌        │
    │  n8n                    81,002       0.7%   ▌        │
    │  (other)                ~76K         0.7%             │
    └──────────────────────────────────────────────────────┘
    Total today: ~10.9M errors
```

> **tonic-structural errors rising**: 41K → 47K/day. Cascade is worsening.

---

## Part 2: Weekly Report (March 14-21, 2026)

### 2.1 Error Volume Trends - Weekly

| Application | Weekly Errors | Daily Avg | Trend |
|-------------|--------------|-----------|-------|
| Cloudflare (combined) | 276,203,114 | 39.5M/day | Stable |
| ue (main app) | 7,003,221 | 1.0M/day | Stable |
| tonic-structural | 312,448 | 44.6K/day | 🔴 Accelerating |
| g2-ai | 934,882 | 133K/day | Rising |
| n8n | 1,821,443 | 260K/day | Stable |

### 2.2 Notable Events This Week

- **Mar 13 → today (8d)**: tonic-worker OOMKilled — no remediation applied
- **Prod `i-04d404140bb0`**: Steady memory growth (+3%/day) since at least Mar 19, low CPU
- **Mar 17**: Shared nodegroup added 2 new nodes (`ip-10-221-37-74`, new)

---

## Prioritized Recommendations

### Immediate

1. **Fix tonic-worker NOW** — 8 days OOMKilled, 45K+ errors/day accelerating. Increase container memory limits in tonic-structural deployment.
2. **Identify pod on `i-04d404140bb0`** — 3-day linear memory growth with no CPU spike. `kubectl get pods --field-selector spec.nodeName=i-04d404140bb0... -A` then `kubectl top pods`.

### This Week

3. **Set memory limit on the leaking pod** — Once identified, patch deployment with appropriate memory limit to trigger OOM kill and restart (clears leak).

---

**Report End** | Generated by Night's Watch | 2026-03-21T08:00Z
