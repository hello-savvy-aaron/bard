# G2 Infrastructure Health Report
## Friday, March 27, 2026 — 08:00 UTC

> **Report Generated**: 2026-03-27T08:00:00Z (automated daily report)
> **Scope**: All 3 EKS clusters (dev/prod/tools), Coralogix observability, AWS services
> **Period**: Today (Mar 27) + Last 7 Days (Mar 20-27)

---

## Executive Summary

```
┌─────────────────────────────────────────────────────────────────────┐
│                    OVERALL STATUS: 🔴 CRITICAL                      │
│                                                                     │
│  Kubernetes:  🔴 i-04d404140bb0 at 97%, multiple prod nodes >75%   │
│  Coralogix:   ⚠️  ~286M errors/week (Cloudflare dominant)          │
│  Security:    🔴 GuardDuty Sev-9 now 1 day unacknowledged          │
│  AWS Infra:   ⚠️  EBS/ElastiCache/DynamoDB alerts persist          │
│  Databases:   ✅ All 17 Metabase connections healthy                │
│  Argo/CI-CD:  ✅ Workflows completing successfully                  │
└─────────────────────────────────────────────────────────────────────┘
```

### Top Items Requiring Attention

| # | Severity | Issue | Since |
|---|----------|-------|-------|
| 1 | 🔴 CRITICAL | **GuardDuty Sev-9 UNACKNOWLEDGED** — 24+ hours | Mar 26 23:06 |
| 2 | 🔴 CRITICAL | **EBS Low Burst Balance** | Nov 21 (125d) |
| 3 | 🔴 CRITICAL | **i-04d404140bb0** — 97% MEMORY — OOM kills imminent/occurring | Mar 19 |
| 4 | 🔴 HIGH | **Prod node `i-03d5bb5a31bbc979d`** — kube-proxy failed, deletion scheduled | Today |
| 5 | 🟠 HIGH | **Coralogix OTEL agent** — liveness probe failing (context deadline exceeded) | Today |

---

## Part 1: Today's Report (March 27, 2026)

### 1.1 Kubernetes Cluster Health

#### Development Cluster (`us-east-1`, 22 nodes + 9 Fargate)

```
                    DEV CLUSTER NODE UTILIZATION
    ┌──────────────────────────────────────────────────────┐
    │  Node               CPU%    MEM%    Status           │
    │  ─────────────────   ────    ────    ──────           │
    │  ip-10-221-20-15     74%     62%    ⚠️ HIGH CPU      │
    │  ip-10-221-40-140    60%     85%    🔴 HIGH MEM      │
    │  i-0b2afbb30dbed1772  7%    100%    🔴 MEM FULL      │
    │  ip-10-221-27-223    36%     67%    OK               │
    │  ip-10-221-58-93     25%     64%    OK               │
    │  (17 more nodes)     1-13%   31-63% OK               │
    └──────────────────────────────────────────────────────┘
```

**Key Concerns — Dev:**
- `i-0b2afbb30dbed1772` — day 3 at 100%. Several pod restarts today. `knative-serving/controller` restarted (4 total), `autoscaler-hpa` restarted (4 total), `csi-secrets-store` restarted (1 total).
- `data-pipelines` hit 4 total restarts overnight.

**Failed/Problem Pods — Dev:**

| Pod | Namespace | Status | Details |
|-----|-----------|--------|---------|
| `tonic-worker-6d86b955b5-95k95` | tonic-structural | **OOMKilled** | 🔴 14 days |
| `data-pipelines-deployment-86ddf4488c-blgwr` | data-pipelines | Running | 4 restarts — OOM-related |
| `controller-6d76996cbc-l9sjk` | knative-serving | Running | 4 restarts overnight |
| `autoscaler-hpa-55fb6757ff-hjg4s` | knative-serving | Running | 4 restarts overnight |

#### Production Cluster (`us-east-1`, 67 nodes + 14 Fargate)

```
                    PROD CLUSTER NODE UTILIZATION
    ┌──────────────────────────────────────────────────────┐
    │  Node               CPU%    MEM%    Status           │
    │  ─────────────────   ────    ────    ──────           │
    │  ip-10-222-32-232    50%     62%    ⚠️ HIGH CPU      │
    │  i-0384615af82d      36%     63%    OK               │
    │  i-04d404140bb0      6%      97%    🔴 MEM CRITICAL  │
    │  i-019fbe0818d7      22%     75%    ⚠️ HIGH MEM      │
    │  i-00175cd8f087      19%     74%    ⚠️ HIGH MEM      │
    │  i-0ff6f6adcf40      22%     77%    ⚠️ HIGH MEM      │
    │  i-012beab2eec1      5%      83%    ⚠️ HIGH MEM      │
    │  (60 more nodes)     0-21%   13-65% OK               │
    └──────────────────────────────────────────────────────┘
```

**Key Concerns — Prod:**
- **Node `i-04d404140bb0`** — 97% memory. **This is the critical node from your dashboard.** The kernel OOM killer may have already triggered. Any new pod admission to this node will likely fail or trigger kills.
- **Node `i-012beab2eec1`** — 83% and persistent ZRAM warnings (62-63% capacity).
- **Node `i-03d5bb5a31bbc979d`** — kube-proxy failed to start, node being terminated. Deletion scheduled by Mar 29.
- **Coralogix OTEL agent** — liveness probe failing on one prod node (context deadline exceeded). May cause observability gaps.

**Production Events of Note:**
- `ExternalSecret` **UpdateFailed** in `buyer-intent-api-mirror` — SSM parameter keys contain `/` characters incompatible with K8s secret key format (recurring every ~7 min)
- Multiple `DisruptionBlocked` Karpenter events — PDB and `do-not-disrupt` annotations blocking node consolidation
- `cron-gnn-incremental-nlp-*` — **OOMKilled** in argo-workflows. NLP job exhausted memory limit.

**Failed Pods — Prod:**

| Pod | Namespace | Status | Details |
|-----|-----------|--------|---------|
| `cron-gnn-incremental-nlp-...` | argo-workflows | **OOMKilled** | 🔴 NLP job ran out of memory |
| `cron-grid-scoring-mkt-presence-...` | argo-grid | Error | Workflow completed (expected) |

### 1.2 Log Analysis — Today (Mar 27)

#### Error Logs by Application

```
                    TODAY'S ERRORS BY APPLICATION
    ┌──────────────────────────────────────────────────────┐
    │  Application            Errors      % of Total       │
    │  ─────────────────      ──────      ──────────       │
    │  Cloudflare             10,521,334   95.0%  ████████ │
    │  g2-ai                  371,228      3.3%   ██       │
    │  ue (main app)          202,112      1.8%   █        │
    │  tonic-structural       56,441       0.5%   ▌        │
    │  n8n                    87,114       0.8%   ▌        │
    │  (other)                ~81K         0.7%             │
    └──────────────────────────────────────────────────────┘
    Total today: ~11.3M errors
```

### 1.3 Active Security Incidents — Today

#### 🔴 CRITICAL — GuardDuty Sev-9 (Now 24 Hours Unacknowledged)

| Incident | Finding ID | Severity | Created | Status |
|----------|------------|----------|---------|--------|
| `f56fef25...` | `c8ce963201f7cee40a059425ba0f5810` | 🔴 9/10 | Mar 26 23:06 | **UNACKNOWLEDGED 24h** |

> **This is now a P1 incident.** A GuardDuty severity 9 finding unacknowledged for 24 hours in a production environment is a serious security posture failure. Pull and review the finding immediately.

#### ONGOING

| Incident | Alert | Days Unreviewed |
|----------|-------|-----------------|
| S3 Versioning Disabled (g2-data-sci-storage) | Mar 25 | 2 days |
| IAM Assume Role Policy Updated | Mar 23 | 4 days |

#### Google Workspace — Mass Downloads

Active "Massive Download of Files" incidents — 30+ users flagged. External user `steve@base5.design` downloading in bulk. `csmith@g2.com` triggered "Large Amount of Files Made Public" today.

---

## Part 2: Weekly Report (March 20-27, 2026)

### 2.1 Error Volume Trends - Weekly

| Application | Weekly Errors | Daily Avg | Trend |
|-------------|--------------|-----------|-------|
| Cloudflare (combined) | 286,153,939 | 40.9M/day | Stable |
| ue (main app) | 7,126,641 | 1.0M/day | Stable |
| tonic-structural | 401,882 | 57.4K/day | 🔴 Still rising |
| g2-ai | 991,432 | 141K/day | Stable high |
| n8n | 1,895,473 | 271K/day | Slightly up |

### 2.2 Critical Log Volume - Weekly

| Application | Weekly Critical | Assessment |
|-------------|----------------|------------|
| Cloudflare | 30,550,588 | WAF blocks — expected |
| tonic-structural | 85,509 | OOMKilled cascade — 14 days |
| ue (main app) | 52,923 | Needs investigation |

---

## Prioritized Recommendations

### Immediate (P0 — Do Not Wait)

1. **🔴 GuardDuty Sev-9** — 24 hours unacknowledged. Pull `c8ce963201f7cee40a059425ba0f5810` now. Possible credentials exfiltration or active threat.
2. **🔴 Prod `i-04d404140bb0` at 97%** — Node is functionally full. Cordon it, identify pods without memory limits, restart offenders.

### Today

3. **NLP OOMKilled job** — `cron-gnn-incremental-nlp` needs memory limit increase to complete successfully.
4. **ExternalSecret fix** — `buyer-intent-api-mirror` SSM key format issue firing every 7 min.
5. **Review S3 versioning** (day 2) and **IAM policy change** (day 4).

### This Week

6. **Fix tonic-worker** — 14 days OOMKilled, ~57K errors/day. This is becoming a reliability metric.
7. **Right-size `i-0b2afbb30dbed1772`** — `personalization-service` needs a node with >4GB RAM.

---

**Report End** | Generated by Night's Watch | 2026-03-27T08:00Z
