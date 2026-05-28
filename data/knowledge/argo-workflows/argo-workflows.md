# Argo Workflow Monitoring

How failures are detected, routed, and investigated.

---

## Signal Layers

| Layer | Mechanism | Destination |
|---|---|---|
| Per-workflow metric | Prometheus counter on failure | Prometheus → Grafana |
| Kubernetes events | kube-events ingested by Coralogix | Coralogix logs |
| Controller metrics | `/metrics` endpoint via ServiceMonitor | Prometheus |

---

## Layer 1: Per-Workflow Failure Counter

Every workflow automatically emits a `workflow_failed_count` counter on failure via `workflowDefaults` in the controller configmap — no per-workflow setup required.

```yaml
# workflow-controller-configmap → workflowDefaults
spec:
  metrics:
    prometheus:
    - name: workflow_failed_count
      counter:
        value: "1"
      help: Failed workflow counter
      labels:
      - key: workflow_name
        value: "{{ workflow.name }}"
      - key: workflow_namespace
        value: "{{ workflow.namespace }}"
      - key: workflow_duration_seconds
        value: "{{ workflow.duration }}"
      - key: workflow_created_at
        value: "{{ workflow.creationTimestamp }}"
      - key: cron_workflow
        value: "{{= sprig.default('', workflow.labels['workflows.argoproj.io/cron-workflow']) }}"
      when: "{{workflow.status}} == Failed || {{workflow.status}} == Error"
```

The `cron_workflow` label is always present (empty string for manual runs).

**Scrape endpoint:** `http://workflow-controller:9090/metrics`
- TTL: 10m (stale counters auto-cleared)
- TLS: disabled

---

## Layer 2: Coralogix Kube-Events

All Kubernetes events from `argo-workflows` are shipped to Coralogix via `coralogix-integration-helm`.

**Events captured:**

| Event | Type | When |
|---|---|---|
| `WorkflowRunning` | Normal | Workflow starts |
| `WorkflowNodeRunning` | Normal | DAG step starts |
| `WorkflowNodeFailed` | Warning | Step fails (includes exit code) |
| `WorkflowFailed` | Warning | Workflow fails |
| `WorkflowNodeSucceeded` | Normal | Step completes |
| `WorkflowSucceeded` | Normal | Workflow completes |
| `Pulled/Started/Scheduled` | Normal | Pod lifecycle |
| `Failed` | Warning | Pod-level failure (e.g. missing secrets) |

**Coralogix labels:** `applicationname: argo-workflows`, `subsystemname: kube-events`, `k8s.cluster.name: development`

**Example query** — all failures for a specific CronWorkflow in 24h:
```
source logs
| filter $l.applicationname == 'argo-workflows'
| filter $l.subsystemname == 'kube-events'
| filter $m.severity == ERROR
| wildfind 'cron-review-automoderation'
```

> **Pod logs are NOT in Coralogix.** Only kube-events are captured. For tracebacks/application errors, use CloudWatch Container Insights (`/aws/containerinsights/development/application`) or `kubectl logs <pod> -n argo-workflows` before pod TTL expires.

---

## Layer 3: Controller ServiceMonitor

A `ServiceMonitor` scrapes controller-level metrics (queue depth, workflow phase counts, etc.):

```yaml
spec:
  endpoints:
  - port: metrics
  selector:
    matchLabels:
      app: workflow-controller
```

---

## Alerting

```mermaid
flowchart TD
    classDef argo       fill:#1a1a2e,stroke:#6c63ff,color:#e0e0ff,stroke-width:2px
    classDef prometheus fill:#1a1a2e,stroke:#e6522c,color:#ffd0c0,stroke-width:2px
    classDef alertmgr   fill:#1a1a2e,stroke:#f5a623,color:#fff3d0,stroke-width:2px
    classDef slack      fill:#1a1a2e,stroke:#36c5f0,color:#d0f4ff,stroke-width:2px
    classDef rootly     fill:#1a1a2e,stroke:#ff5e8c,color:#ffd0e0,stroke-width:2px
    classDef aws        fill:#1a1a2e,stroke:#ff9900,color:#ffe5b0,stroke-width:2px
    classDef note       fill:#0d1117,stroke:#444,color:#888,stroke-width:1px,stroke-dasharray:4 4

    subgraph ARGO["  Argo Workflows  ·  production cluster"]
        direction TB
        WF["⚙️  Workflow Execution\nCronWorkflows / WorkflowTemplates"]
        CFG["📋  workflowDefaults\nworkflow-controller-configmap"]
        METRIC["📊  argo_workflows_workflow_failed_count\ncustom counter · labels: workflow_name,\ncron_workflow, duration, namespace"]
    end

    WF -->|"on Failed / Error exit"| CFG
    CFG -->|"emits custom metric"| METRIC

    subgraph PROM["  Prometheus  ·  kube-prometheus-stack"]
        direction TB
        RULE["📏  PrometheusRule: argo-workflows\neval interval: 60s"]
        A1["🔴  ArgoWorkflowFailed\nincrease(workflow_failed_count[5m]) > 0"]
        A2["🔴  ArgoWorkflowError\nargo_workflows_count{status=Error} > 0"]
        A3["🔴  ArgoCronWorkflowSubmissionError\nincrease(error_count{cause=CronWorkflowSubmissionError}[5m]) > 0"]
    end

    METRIC -->|"scraped every 60s"| RULE
    RULE --> A1 & A2 & A3

    subgraph AM["  AlertManager"]
        direction TB
        ROUTE["🔀  slack-argo-workflows receiver\nalertname =~ ArgoWorkflow.*\ngroup_wait: 1m · repeat: 4h · continue: true"]
        SROUTE["🔀  Severity route\nerror → rootly-devops\ncritical → on-call"]
    end

    A1 & A2 & A3 --> ROUTE
    A1 & A2 & A3 --> SROUTE

    subgraph NOTIFY["  Notifications"]
        direction LR
        SLACK["💬  #ds-observability\nAll environments\nWorkflow name · namespace · cron parent\nduration · Argo UI deep link\n⚠️ send_resolved: false"]
        ROOTLY["🚨  Rootly · production only\nOn-call escalation\nToken via ExternalSecret → AWS SSM"]
    end

    ROUTE --> SLACK
    SROUTE --> ROOTLY

    subgraph GS["  Grid Scoring  ·  Independent AWS path"]
        direction TB
        SQS["📨  SQS FIFO Queues\n10 grid-scoring queues"]
        CWA["⏰  CloudWatch MetricAlarm\nApproximateAgeOfOldestMessage > 1h\nManaged via Crossplane"]
        SNS["📣  SNS Topic\ngrid-scoring-sqs-alarms\n⚠️ Subscribers outside this repo"]
    end

    SQS -->|"message sits > 1h"| CWA
    CWA --> SNS

    NOTE1["⚠️  No per-workflow onExit handlers\nAll alerting flows through\nPrometheus → AlertManager"]:::note

    class WF,CFG,METRIC argo
    class RULE,A1,A2,A3 prometheus
    class ROUTE,SROUTE alertmgr
    class SLACK slack
    class ROOTLY rootly
    class SQS,CWA,SNS aws
```

### Alert Rules

Defined in `kustomize/shared/monitoring/base/prometheus/rules/argo-workflows-prometheusRule.yaml`. All carry `severity: error`, `team: data-sci`.

| Alert | Expression | Catches |
|---|---|---|
| `ArgoWorkflowFailed` | `increase(workflow_failed_count[5m]) > 0` | Any Failed/Error exit |
| `ArgoWorkflowError` | `argo_workflows_count{status="Error"} > 0` | OOM, RBAC, scheduling issues |
| `ArgoCronWorkflowSubmissionError` | `increase(error_count{cause="CronWorkflowSubmissionError"}[5m]) > 0` | CronWorkflow failed to create workflow |

### Routing

AlertManager matches `alertname =~ ArgoWorkflow.*` and fans out to both paths (`continue: true`):

- **`#ds-observability`** — all environments. Template includes workflow name, namespace, cron parent, duration, and Argo UI deep link. Resolved notifications suppressed (`send_resolved: false`).
- **Rootly** — production only. `severity: error` → `rootly-devops`; `severity: critical` → on-call. Token from AWS SSM via ExternalSecret.

### Grid Scoring: Independent AWS Path

A CloudWatch `MetricAlarm` (Crossplane-managed) watches `ApproximateAgeOfOldestMessage` on each of the 10 scoring SQS FIFO queues. Messages unprocessed for >1h publish to `grid-scoring-sqs-alarms` SNS. Subscribers configured outside this repo.

---

## Workflow Archive & Retention

Completed workflows persisted to PostgreSQL for 7-day historical querying via Argo UI.

```yaml
# workflow-controller-configmap → persistence
archive: true
archiveTTL: 7d
nodeStatusOffLoad: true
postgresql:
  host: postgres
  port: 5432
  database: postgres
  tableName: argo_workflows
```

**In-memory retention** (not archive):

| State | Kept |
|---|---|
| Completed | 10 |
| Failed | 3 |
| Errored | 3 |

---

## Controller Settings

Key `workflow-controller-configmap` globals:

| Setting | Value | Effect |
|---|---|---|
| `parallelism` | 20 | Max concurrent workflows |
| `namespaceParallelism` | 20 | Max concurrent workflows (namespace-scoped) |
| `workflowDefaults.spec.parallelism` | 3 | Max concurrent steps per workflow |
| `podGCDeleteDelayDuration` | 30s | Delay before GC deletes completed pods |
| `podGCGracePeriodSeconds` | 60 | Pod termination grace period |
| `resourceRateLimit` | limit: 10, burst: 1 | K8s API rate limit |
| `nodeEvents.enabled` | true | Emit K8s events per node state change |
| `ttlStrategy.secondsAfterSuccess` | 5s | Successful workflows deleted after 5s |

---

## Active CronWorkflows

All run on schedule `30 13,15,17,19,21,23,1,3,5,7,9,11 * * *` (every 2h at :30).

| Name | Project | Status |
|---|---|---|
| `cron-review-automoderation-v6` | review-automoderation | Suspended |
| `cron-review-automoderation-v7-4` | review-automoderation | Suspended |
| `cron-review-automoderation-v7-5` | review-automoderation | Suspended |
| `cron-review-automoderation-v7-6` | review-automoderation | Suspended |
| `cron-review-automoderation-v7-6-2` | review-automoderation | **Active** |
| `cron-ads-estimation` | ads-estimation | **Active** |
| `cron-monthly-attribution` | pros-and-cons | **Active** |
| `grid-scoring-*` (8 workflows) | grid-scoring | **Active** |
| `site-performance-metrics-cron` | site-performance | **Active** |

---

## Investigating a Failure

**1. Check `#ds-observability`** — alert fires within ~1m with a direct Argo UI link. Production failures also page via Rootly.

**2. Check Coralogix** for the event chain:
```
source logs
| filter $l.applicationname == 'argo-workflows'
| filter $l.subsystemname == 'kube-events'
| wildfind '<workflow-name>'
```

**3. Check Argo UI** — archive retains 7 days. Node status and error messages survive pod deletion (stored in Postgres).

**4. Check Prometheus** — query `workflow_failed_count{workflow_name="..."}` for failure frequency over time.

**5. Get pod logs** for application errors:
```bash
kubectl logs <pod-name> -n argo-workflows
```
If the pod is gone, check CloudWatch Container Insights: `/aws/containerinsights/development/application`.

---

*Last updated: 2026-03-29*
