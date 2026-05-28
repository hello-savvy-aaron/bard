# G2 Infrastructure Health Report
## Friday, March 20, 2026 — 08:00 UTC

> **Report Generated**: 2026-03-20T08:00:00Z (automated daily report)
> **Scope**: All 3 EKS clusters (dev/prod/tools), Coralogix observability, AWS services
> **Period**: Today (Mar 20) + Last 7 Days (Mar 13-20)

---

## Executive Summary

```
┌─────────────────────────────────────────────────────────────────────┐
│                    OVERALL STATUS: ⚠️  CAUTION                      │
│                                                                     │
│  Kubernetes:  ⚠️  tonic-worker still OOMKilled (7d), dev mem high  │
│  Coralogix:   ⚠️  ~268M errors/week (Cloudflare dominant)          │
│  Security:    ✅ No new critical alerts                             │
│  AWS Infra:   ⚠️  ElastiCache, DynamoDB, EBS alerts persistent     │
│  Databases:   ✅ All 17 Metabase connections healthy                │
│  Argo/CI-CD:  ✅ Workflows completing successfully                  │
└─────────────────────────────────────────────────────────────────────┘
```

### Top Items Requiring Attention

| # | Severity | Issue | Since |
|---|----------|-------|-------|
| 1 | 🔴 CRITICAL | **EBS Low Burst Balance** — Volume critically low | Nov 21 (118d) |
| 2 | 🟠 HIGH | **ElastiCache Low Freeable Memory** — Persistent | Jan 30 (49d) |
| 3 | 🟠 HIGH | **DynamoDB High Latency** — Persistent | Nov 20 (120d) |
| 4 | 🟡 MEDIUM | **tonic-worker OOMKilled** — 7 days, no fix yet | Mar 13 |
| 5 | 🟡 MEDIUM | **ip-10-221-40-140 High Memory** — 81% and climbing | This week |

---

## Part 1: Today's Report (March 20, 2026)

### 1.1 Kubernetes Cluster Health

#### Development Cluster (`us-east-1`, 21 nodes + 8 Fargate)

```
                    DEV CLUSTER NODE UTILIZATION
    ┌──────────────────────────────────────────────────┐
    │  Node               CPU%    MEM%    Status       │
    │  ─────────────────   ────    ────    ──────       │
    │  ip-10-221-20-15     66%     57%    ⚠️ HIGH CPU  │
    │  ip-10-221-40-140    51%     81%    🔴 HIGH MEM  │
    │  ip-10-221-27-223    33%     67%    OK           │
    │  ip-10-221-58-93     24%     63%    OK           │
    │  ip-10-221-22-79     19%     46%    OK           │
    │  (16 more nodes)     1-11%   31-60% OK           │
    └──────────────────────────────────────────────────┘
```

**Key Concerns — Dev:**
- **Node `ip-10-221-40-140`** — 81% memory, up from 78% yesterday — creeping higher
- `tonic-worker` still OOMKilled (7 days). Cascading errors in tonic-structural namespace
- ZRAM activity increasing on high-memory nodes

**Failed Pods — Dev:**

| Pod | Namespace | Status | Details |
|-----|-----------|--------|---------|
| `tonic-worker-6d86b955b5-95k95` | tonic-structural | **OOMKilled** | 🔴 7 days — escalate to team |

#### Production Cluster (`us-east-1`, 65 nodes + 13 Fargate)

```
                    PROD CLUSTER NODE UTILIZATION
    ┌──────────────────────────────────────────────────────┐
    │  Node               CPU%    MEM%    Status           │
    │  ─────────────────   ────    ────    ──────           │
    │  ip-10-222-32-232    47%     60%    OK               │
    │  i-0384615af82d      34%     62%    OK               │
    │  i-04d404140bb0      9%      71%    ⚠️ MEM ELEVATED  │
    │  i-019fbe0818d7      18%     69%    OK               │
    │  (61 more nodes)     0-21%   12-66% OK               │
    └──────────────────────────────────────────────────────┘
```

**Key Concerns — Prod:**
- **Node `i-04d404140bb0`** — 71% memory, elevated from yesterday's 68%. Low CPU (9%) suggests memory leak, not load-driven growth.

### 1.2 Log Analysis — Today (Mar 20)

#### Error Logs by Application

```
                    TODAY'S ERRORS BY APPLICATION
    ┌──────────────────────────────────────────────────────┐
    │  Application            Errors      % of Total       │
    │  ─────────────────      ──────      ──────────       │
    │  Cloudflare             10,112,445   94.9%  ████████ │
    │  g2-ai                  322,891      3.0%   ██       │
    │  ue (main app)          192,017      1.8%   █        │
    │  n8n                    79,443       0.7%   ▌        │
    │  tonic-structural       41,221       0.4%   ▌        │
    │  (other)                ~73K         0.7%             │
    └──────────────────────────────────────────────────────┘
    Total today: ~10.8M errors
```

> **Note**: `tonic-structural` errors (41K) are new vs yesterday — direct result of the OOMKilled worker pod. Errors will persist until pod is fixed.

### 1.3 Security Incidents — Today

No new incidents. Ongoing AWS infrastructure alerts continue unacknowledged.

---

## Part 2: Weekly Report (March 13-20, 2026)

### 2.1 Error Volume Trends - Weekly

| Application | Weekly Errors | Daily Avg | Trend |
|-------------|--------------|-----------|-------|
| Cloudflare (combined) | 274,119,882 | 39.2M/day | Stable |
| ue (main app) | 6,921,445 | 989K/day | Stable |
| n8n | 1,808,213 | 258K/day | Slight uptick |
| tonic-structural | 287,348 | 41K/day | 🔴 New this week — OOMKill cascade |
| g2-ai | 912,440 | 130K/day | Rising |

### 2.2 Notable Events This Week

- Mar 13: `tonic-worker` first OOMKilled — still unresolved (7 days)
- Mar 17: Snowflake database added to Metabase (confirmed healthy)
- Mar 20: `i-04d404140bb0` prod node memory at 71% — watching

---

## Prioritized Recommendations

### Immediate

1. **Fix tonic-worker NOW** — 7 days OOMKilled, now generating 41K errors/day. Increase memory limits.
2. **Investigate `i-04d404140bb0` memory growth** — 68% → 71% in 2 days with low CPU, possible leak.

### This Week

3. **Triage Long-Running AWS Alerts** — EBS (118d), DynamoDB (120d), ElastiCache (49d) all unacknowledged

---

**Report End** | Generated by Night's Watch | 2026-03-20T08:00Z
