# G2 Infrastructure State Report
## Saturday, March 28, 2026 — 08:09 UTC

> **Report Generated**: 2026-03-28T08:09:33Z (automated multi-system audit)
> **Scope**: All 3 EKS clusters (dev/prod/tools), Coralogix observability, AWS services, databases
> **Period**: Today (Mar 28) + Last 7 Days (Mar 21-28)

---

## Executive Summary

```
┌─────────────────────────────────────────────────────────────────────┐
│                    OVERALL STATUS: ⚠️  CAUTION                      │
│                                                                     │
│  Kubernetes:  ✅ Healthy (minor ZRAM warnings)                      │
│  Coralogix:   ⚠️  286M+ errors/week (Cloudflare dominant)          │
│  Security:    🔴 1 CRITICAL GuardDuty alert (severity 9)           │
│  AWS Infra:   ⚠️  ElastiCache low memory, DynamoDB high latency    │
│  Databases:   ✅ All 17 Metabase connections healthy                │
│  Argo/CI-CD:  ✅ Workflows completing successfully                  │
└─────────────────────────────────────────────────────────────────────┘
```

### Top 5 Items Requiring Attention

| # | Severity | Issue | Since |
|---|----------|-------|-------|
| 1 | 🔴 CRITICAL | **GuardDuty Critical Alert** — Severity 9 finding (ID: `c8ce96...`) unacknowledged | Mar 26 |
| 2 | 🔴 CRITICAL | **EBS Low Burst Balance** — Volume running critically low | Nov 21 (ongoing) |
| 3 | 🟠 HIGH | **ElastiCache Low Freeable Memory** — Cache cluster memory pressure | Jan 30 (ongoing) |
| 4 | 🟠 HIGH | **DynamoDB High Latency** — Persistent table latency issues | Nov 20 (ongoing) |
| 5 | 🟡 MEDIUM | **Google Workspace Mass Downloads** — 30+ users flagged for bulk file downloads | Ongoing |

---

## Part 1: Today's Report (March 28, 2026)

### 1.1 Kubernetes Cluster Health

#### Development Cluster (`us-east-1`, 23+ nodes + 9 Fargate)

```
                    DEV CLUSTER NODE UTILIZATION
    ┌──────────────────────────────────────────────────┐
    │  Node               CPU%    MEM%    Status       │
    │  ─────────────────   ────    ────    ──────       │
    │  ip-10-221-20-15     73%     59%    ⚠️ HIGH CPU  │
    │  ip-10-221-40-140    65%     85%    🔴 HIGH MEM  │
    │  i-04a963498ba5      52%     60%    ⚠️ HIGH CPU  │
    │  ip-10-221-27-223    35%     68%    OK           │
    │  ip-10-221-58-93     25%     67%    OK           │
    │  ip-10-221-22-79     18%     46%    OK           │
    │  i-0b2afbb30dbe      9%     100%    🔴 MEM FULL  │
    │  (14 more nodes)     1-9%   32-66%  OK           │
    └──────────────────────────────────────────────────┘
```

**Key Concerns — Dev:**
- **Node `i-0b2afbb30dbed1772`** — 100% memory utilization (ZRAM at 10.6% but memory saturated)
- **Node `ip-10-221-40-140`** — 85% memory, 65% CPU — heavy workload
- **Node `ip-10-221-20-15`** — 73% CPU — running hot
- Multiple nodes showing **ZRAM high usage warnings** (43-68% capacity)

**Failed Pods — Dev:**

| Pod | Namespace | Status | Details |
|-----|-----------|--------|---------|
| `cron-review-automoderation-v7-6-2-...` | argo-workflows | Error | Completed workflow (expected) |
| `review-automoderation-executor-...` | argo-workflows | Error | Completed workflow (expected) |
| `tonic-worker-6d86b955b5-95k95` | tonic-structural | **OOMKilled** | 🔴 15 days old — persistent memory issue |

#### Production Cluster (`us-east-1`, 67+ nodes + 14 Fargate)

```
                    PROD CLUSTER NODE UTILIZATION
    ┌──────────────────────────────────────────────────────┐
    │  Node               CPU%    MEM%    Status           │
    │  ─────────────────   ────    ────    ──────           │
    │  ip-10-222-32-232    50%     62%    ⚠️ HIGH CPU      │
    │  i-0384615af82d      36%     63%    OK               │
    │  i-0db50943b07c      30%     37%    OK               │
    │  i-038934ee2712      29%     40%    OK               │
    │  i-019fbe0818d7      23%     75%    ⚠️ HIGH MEM      │
    │  i-00175cd8f087      20%     74%    ⚠️ HIGH MEM      │
    │  i-0ff6f6adcf40      23%     77%    ⚠️ HIGH MEM      │
    │  i-04d404140bb0      6%      97%    🔴 MEM CRITICAL  │
    │  i-012beab2eec1      5%      83%    ⚠️ HIGH MEM      │
    │  (58 more nodes)     0-21%   13-72% OK               │
    └──────────────────────────────────────────────────────┘
```

**Key Concerns — Prod:**
- **Node `i-04d404140bb0c068e`** — **97% memory** — critically close to OOM
- **Node `i-012beab2eec1bff66`** — 83% memory with persistent ZRAM warnings (62-63%)
- **Node `i-0ff6f6adcf40806f1`** — 77% memory
- **Node `i-03d5bb5a31bbc979d`** — Being terminated (kube-proxy failed to start, deletion scheduled by Mar 29)
- **Coralogix OTEL agent liveness probe failing** on node `i-0...` (context deadline exceeded)

**Failed Pods — Prod:**

| Pod | Namespace | Status | Details |
|-----|-----------|--------|---------|
| `cron-grid-scoring-mkt-presence-v7-...` | argo-grid | Error | Workflow completed |
| `cron-grid-scoring-software-satisfaction-...` | argo-grid | Error | Workflow completed |
| `cron-gnn-incremental-nlp-...` | argo-workflows | **OOMKilled** | 🔴 NLP job ran out of memory |

**Production Events of Note:**
- `ExternalSecret` **UpdateFailed** in `buyer-intent-api-mirror` — SSM parameter keys contain `/` characters incompatible with K8s secret key format (recurring every ~7 min)
- Multiple `DisruptionBlocked` events — Karpenter cannot consolidate nodes due to PDB constraints and `do-not-disrupt` annotations
- Argo Workflows completing successfully (review automoderation, grid scoring reports)

### 1.2 Log Analysis — Today (Mar 28, 00:00-08:15 UTC)

#### Error Logs by Application

```
                    TODAY'S ERRORS BY APPLICATION
    ┌──────────────────────────────────────────────────────┐
    │  Application            Errors      % of Total       │
    │  ─────────────────      ──────      ──────────       │
    │  Cloudflare             10,533,769   95.1%  ████████ │
    │  g2-ai                  379,046      3.4%   ██       │
    │  ue (main app)          204,419      1.8%   █        │
    │  n8n                    87,828       0.8%   ▌        │
    │  external-snapshotter   57,099       0.5%             │
    │  opencost               44,341       0.4%             │
    │  kube-system            25,210       0.2%             │
    │  default                17,837       0.2%             │
    │  crossplane             6,216        <0.1%            │
    │  argo-rollouts          2,972        <0.1%            │
    │  kafka-ui               2,450        <0.1%            │
    │  unsurvey               2,362        <0.1%            │
    │  buyer-intent-api       317          <0.01%           │
    └──────────────────────────────────────────────────────┘
    Total today: ~11.1M errors (8hrs)
```

#### Critical Logs — Today

```
    ┌────────────────────────────────────────────────┐
    │  Application       Critical Logs    Concern    │
    │  ─────────────     ─────────────    ───────    │
    │  Cloudflare        960,919          ⚠️ HIGH   │
    │  cx-metrics        48               LOW        │
    │  ue                2                LOW        │
    │  production        1                LOW        │
    └────────────────────────────────────────────────┘
```

> **Assessment**: Cloudflare dominates error and critical logs (~95%). These are likely WAF/HTTP request blocks and edge errors — high volume but expected for a major web property. The `g2-ai` errors (379K) warrant investigation. `ue` (main app) at 204K errors in 8hrs is notable.

#### Warning Logs — Today

```
    ┌──────────────────────────────────────────────────┐
    │  Application          Warnings     Concern       │
    │  ─────────────        ────────     ───────       │
    │  g2-ai                1,137,775    ⚠️ VERY HIGH │
    │  milvus               783,193      ⚠️ HIGH      │
    │  ip-enrichment        341,241      ⚠️ MODERATE  │
    │  ue                   137,649      MODERATE      │
    │  kafka-ui             29,350       LOW           │
    │  GDC-MWAA-DEV         17,652       LOW           │
    │  production           17,528       LOW           │
    │  GDC-MWAA-PROD        16,387       LOW           │
    │  buyer-intent-api     1,755        LOW           │
    └──────────────────────────────────────────────────┘
```

> **Assessment**: `g2-ai` generating 1.1M warnings in 8 hours is significant. Combined with 379K errors, this service appears stressed. `milvus` (vector DB) at 783K warnings suggests query issues or resource pressure.

### 1.3 Active Security Incidents — Today

#### CRITICAL — Requires Immediate Action

| Incident | Alert | Severity | Created | Status |
|----------|-------|----------|---------|--------|
| `f56fef25...` | **Amazon GuardDuty Critical Severity Alert** | 🔴 9/10 | Mar 26 23:06 | **Unacknowledged** |

**GuardDuty Finding Details:**
- Finding ID: `c8ce963201f7cee40a059425ba0f5810`
- Severity: **9** (Critical)
- Has triggered 2 alert events
- **Still unacknowledged after 2+ days** — this needs immediate attention

#### HIGH — Active Error-Severity Incidents This Week

| Incident | Alert | Details | Created |
|----------|-------|---------|---------|
| `c750ed60...` | **S3 Versioning Discovery → Disable/Deletion** | Bucket: `g2-data-sci-storage`, User: `terraform_role` | Mar 25 |
| `ad57236d...` | **AWS IAM Assume Role Policy Updated** | IAM policy modification detected | Mar 23 |

#### ONGOING — Infrastructure Alerts (Unacknowledged)

| Alert | Type | Severity | Since | Duration |
|-------|------|----------|-------|----------|
| ElastiCache Low Freeable Memory | Metric | 🟠 Error | Jan 30 | **57 days** |
| DynamoDB High Latency | Metric | 🟠 Error | Nov 20 | **128 days** |
| EBS Low Burst Balance | Metric | 🔴 Critical | Nov 21 | **127 days** |
| Data Volume up >100% vs yesterday | Time Relative | 🟡 Warning | Nov 22 | **126 days** |
| Too many AssumedRole API calls | Standard | 🟡 Warning | Nov 20 | **128 days** |
| Okta Multiple Login Failures | Standard | 🟡 Warning | Mar 28 00:11 | **Today** |

#### Google Workspace — Mass File Downloads (30+ Users Flagged)

Active "Massive Download of Files" incidents for these users (all unacknowledged):

```
mryan, rhill, nshin, nhill, ssinclair, kfernandes,
dmaria, sshah, schval, yrustagi, mgregg, kseale,
bvaldez, otannenbaum, dfaulk, ngermanski,
bsummers-miller, alondon, ccozad, cmadigan,
smckinney, bwallach, mcalvello, mchen, estein,
astevens, jlove, mnazam, jgardynski, btowbin,
mlydon, godard, pfurtado, skoppes, mpuglielli,
csmith, acrivello, steve@base5.design (external!)
```

> **🔴 Notable**: `steve@base5.design` is an **external user** performing mass downloads. Additionally, `csmith@g2.com` also triggered a "Large Amount of Files Made Public" alert on Mar 27.

#### Other Security Alerts Firing

- **Okta MFA Disable/Suspend Attempts** — ongoing since Dec 4
- **Okta Unfamiliar Non-Browser User-Agent** — ongoing since Dec 11
- **Okta Multiple Login Failures from IP `71.247.220.251`** — triggered today (Mar 28 00:11)

---

## Part 2: Weekly Report (March 21-28, 2026)

### 2.1 Error Volume Trends - Weekly

| Application | Weekly Errors | Daily Avg | Trend |
|-------------|--------------|-----------|-------|
| Cloudflare (combined) | 286,153,939 | 40.9M/day | Stable - expected WAF volume |
| ue (main app) | 7,126,641 | 1.0M/day | Monitor - high for core app |
| n8n | 1,895,473 | 271K/day | Elevated - workflow errors |
| external-snapshotter | 1,171,148 | 167K/day | Infrastructure noise |
| g2-ai | 991,432 | 142K/day | Rising - AI service stressed |
| opencost | 955,939 | 137K/day | Infrastructure noise |
| kube-system | 545,505 | 78K/day | Normal K8s operations |
| unsurvey | 187,134 | 27K/day | Monitor |
| tonic-structural | 173,269 | 25K/day | Related to OOMKilled pod |
| buyer-intent-api | 33,780 | 4.8K/day | Acceptable |

### 2.2 Critical Log Volume - Weekly

| Application | Weekly Critical | Assessment |
|-------------|----------------|------------|
| Cloudflare | 30,550,588 | WAF blocks - expected |
| tonic-structural | 85,509 | OOMKilled worker cascading |
| ue (main app) | 52,923 | Needs investigation - 7.5K/day |
| ue-staging-1 | 3,542 | Staging environment |
| ue-staging-2 | 2,718 | Staging environment |

### 2.3 Database Infrastructure

All 17 Metabase database connections healthy (sync complete):

| Database | Engine | Version | Notes |
|----------|--------|---------|-------|
| G2 Admin | PostgreSQL | 16.8 | Primary admin DB |
| Aggregates | PostgreSQL | 16.8 | OK |
| AnalyticsDB | PostgreSQL | 16.8 | OK |
| Buyer Intent | PostgreSQL | 16.8 | OK |
| Companies Service | PostgreSQL | 16.8 | OK |
| G2AI | PostgreSQL | 16.8 | OK |
| IP Enrichment | PostgreSQL | 16.8 | OK |
| Tracking | PostgreSQL | 16.8 | OK |
| Unsurvey | PostgreSQL | 16.8 | OK |
| Zoominfo | PostgreSQL | 16.8 | OK |
| BlogDB | MySQL | - | OK |
| DevLake | MySQL | 8.4.6 | OK |
| GA 360 | BigQuery | - | OK |
| Snowflake | Snowflake | 10.10.2 | New - added Mar 17 |
| SegmentDW | PostgreSQL | **12.8** | **EOL risk - upgrade needed** |

### 2.4 Kubernetes Namespace Overview

80+ active namespaces across development cluster including: ai-playbooks, analytics-api, argo-workflows, buyer-intent-api, companies-service, fission, g2-mcp-server, gnn, ip-enrichment, jupyterhub, kafka-msk, knative-serving, milvus, mlflow, monitoring, opensandbox-opencode, openai-app, snowflake-mcp, tracking-api, ue-staging-1, ue-staging-2, unsurvey, wren-ai, and many more.

---

## Suspicious Items Summary

| # | Severity | Item | Details |
|---|----------|------|---------|
| 1 | CRITICAL | GuardDuty Sev-9 Finding | Unacknowledged 2+ days. Needs immediate investigation |
| 2 | CRITICAL | External User Mass Downloads | steve@base5.design (non-G2) bulk downloading files |
| 3 | HIGH | S3 Versioning Disable | terraform_role disabled versioning on g2-data-sci-storage (Mar 25) |
| 4 | HIGH | Prod Node 97% Memory | Node i-04d404140bb0c068e nearly OOM in production |
| 5 | HIGH | 3 Long-Running Infra Alerts | ElastiCache, DynamoDB, EBS unacked 57-128 days |
| 6 | MEDIUM | g2-ai Service Stress | 1.5M warnings+errors in 8 hours today |
| 7 | MEDIUM | OOMKilled Pods | tonic-worker (dev 15d), GNN NLP job (prod) |
| 8 | MEDIUM | Okta Login Failures | Multiple failed logins from 71.247.220.251 today |
| 9 | LOW | ExternalSecret Failures | buyer-intent-api-mirror SSM key format issue |
| 10 | LOW | 30+ GWorkspace Download Alerts | Likely noisy but all unacknowledged |

---

## Prioritized Recommendations

### Immediate (Today)

1. **ACK + Investigate GuardDuty Critical** - Severity 9 finding unacknowledged 2 days. Check finding c8ce963201f7cee40a059425ba0f5810
2. **Investigate External User Downloads** - steve@base5.design downloading in bulk. Verify authorized or revoke
3. **Check Prod Node Memory** - i-04d404140bb0c068e at 97% mem. Cordon/drain if needed

### This Week

4. **Triage Long-Running AWS Alerts** - ElastiCache (57d), DynamoDB (128d), EBS (127d) all unacknowledged
5. **Investigate g2-ai Error Volume** - 379K errors + 1.1M warnings in 8hrs
6. **Fix tonic-worker OOMKilled** - Stuck 15 days in dev. Increase memory limits
7. **Review S3 Versioning Change** - terraform_role disabled versioning on data-sci bucket

### Next Sprint

8. **Fix ExternalSecret Key Format** - buyer-intent-api-mirror SSM params need rewrite rules
9. **Upgrade SegmentDW** - PostgreSQL 12.8 approaching EOL. Plan upgrade to 16.x
10. **Tune Google Workspace Alerts** - 30+ download alerts creating noise. Adjust thresholds
11. **Address ZRAM Warnings** - Multiple dev nodes showing 43-68% ZRAM usage

---

## Infrastructure Topology

```
                        G2 Infrastructure Overview
    
    AWS us-east-1 (Dev: 975049976121 | Prod: 637423250559)
    
    EKS Clusters:
    +------------------+    +------------------+    +------------------+
    |   DEVELOPMENT    |    |   PRODUCTION     |    |     TOOLS        |
    |   23 nodes       |    |   67 nodes       |    |   CI/CD infra    |
    |   9 Fargate      |    |   14 Fargate     |    |   ArgoCD         |
    |   80+ namespaces |    |   Core services  |    |   Argo Workflows |
    +------------------+    +------------------+    +------------------+
            |                       |                       |
            v                       v                       v
    +---------------------------------------------------------------+
    |                     Shared Services                           |
    |  17 Databases (Postgres/MySQL/BigQuery/Snowflake)             |
    |  ElastiCache | DynamoDB | S3 | MSK Kafka                     |
    |  Milvus (Vector DB) | Cloudflare (WAF/CDN)                   |
    +---------------------------------------------------------------+
            |                       |                       |
            v                       v                       v
    +------------------+    +------------------+    +------------------+
    |   Observability  |    |    Security      |    |   Data/ML        |
    |   Coralogix      |    |   GuardDuty      |    |   MWAA/Airflow   |
    |   OpenTelemetry  |    |   Okta SSO       |    |   JupyterHub     |
    |   OpenCost       |    |   Cisco Umbrella |    |   MLflow          |
    |   Prometheus     |    |   CloudTrail     |    |   Wren AI         |
    +------------------+    +------------------+    +------------------+
```

---

**Report End** | Generated by Prometheus Infrastructure Audit | 2026-03-28T08:09Z
