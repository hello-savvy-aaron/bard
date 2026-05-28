# Prometheus

**Owner:** Platform Team - SRE
**Last Updated:** December 1, 2025
**Related Tickets:** [PE-442](https://g2crowd.atlassian.net/browse/PE-442) (AlertManager Migration to Rootly)

---

## What is Prometheus?

Prometheus is an open-source monitoring and alerting toolkit designed for reliability and scalability. It's the backbone of G2's Kubernetes infrastructure monitoring, collecting metrics from all cluster components and applications, storing them in a time-series database, and evaluating alert rules to detect issues before they impact customers.

**Key Capabilities:**
1. **Metrics Collection** - Scrapes metrics from applications and infrastructure
2. **Time-Series Database** - Stores all metrics with timestamps for historical analysis
3. **Querying** - Powerful query language (PromQL) for analyzing metrics
4. **Alert Generation** - Evaluates rules continuously and fires alerts when conditions are met

---

## Prometheus in G2's Stack

### The Complete Monitoring Pipeline

```
Applications & Infrastructure
  ↓ (expose metrics via /metrics endpoints)
Prometheus Server (scrapes & stores metrics every 15-30s)
  ↓ (evaluates 135+ alert rules continuously)
Fires Alerts when thresholds exceeded
  ↓ (sends alerts to)
AlertManager (groups, deduplicates, routes alerts)
  ↓ (delivers to incident management)
Rootly (creates incidents, pages on-call engineers)
  ↓
SRE Team responds and resolves
```

### The Three Core Components

#### 1. Prometheus Server

**Location:** `kustomize/shared/monitoring/base/prometheus/`

**Deployment:**
* **Namespace:** monitoring
* **Version:** v2.51.2 (Prometheus Operator/kube-prometheus stack)
* **Storage:** 100Gi EBS volume
* **Retention:** 30 days
* **Memory:** 800Mi requests, 2Gi limits
* **Scrape Interval:** 30 seconds (global default)

#### 2. PrometheusRules (Alert Definitions)

**Location:** `kustomize/shared/monitoring/base/` (8 files)

**G2's Alert Rules (135 total):**

1. **alertmanager-prometheusRule.yaml** (13 alerts) - AlertManager health, Blackbox Exporter HTTP/SSL checks
2. **kubePrometheus-prometheusRule.yaml** (2 alerts) - General Prometheus health, Watchdog heartbeat
3. **kubernetesControlPlane-prometheusRule.yaml** (56 alerts) - API Server, Scheduler, Controller Manager, Kubelet, CoreDNS
4. **kubeStateMetrics-prometheusRule.yaml** (4 alerts) - Kubernetes object state monitoring
5. **nodeExporter-prometheusRule.yaml** (25 alerts) - Server health (CPU, memory, disk, network)
6. **prometheus-prometheusRule.yaml** (22 alerts) - Prometheus server self-monitoring
7. **prometheusOperator-prometheusRule.yaml** (10 alerts) - Prometheus Operator health, Argo Workflow monitoring
8. **grafana-prometheusRule.yaml** (3 alerts) - Grafana dashboard health

**Example Alert Rule:**

```yaml
- alert: HighCPUUsage
  expr: container_cpu_usage_seconds_total > 0.8
  for: 5m
  labels:
    severity: error
  annotations:
    summary: "High CPU usage on {{ $labels.pod }}"
    description: "CPU usage is {{ $value }}% on pod {{ $labels.pod }}"
```

#### 3. AlertManager (Alert Routing)

**Location:** `kustomize/shared/monitoring/base/alertmanager/`

**Key Features:**
* **Grouping:** Waits 30s to collect related alerts
* **Inhibition:** Critical alerts suppress lower severity
* **Routing:** Different severities go to different receivers
* **Rate Limiting:** Prevents alert storms

---

## Alert Severity Levels

| Severity | Purpose | Routing |
| --- | --- | --- |
| **critical** | Most severe infrastructure failures | Critical receiver |
| **error** | Infrastructure issues requiring attention | rootly-devops receiver |
| **alert** | Application-level failures | rootly-argo-workflow receiver |
| **warning** | Issues needing review but not urgent | Non-Rootly receivers |
| **info** | Informational alerts | Logged only |
| **none** | Special alerts (e.g., Watchdog heartbeat) | Watchdog receiver |

---

## AlertManager Configuration

### Routing Rules

**Alert Grouping:**

```yaml
route:
  group_by: [namespace]  # Group alerts by K8s namespace
  group_wait: 30s        # Wait 30s to collect related alerts
  group_interval: 5m     # Send updates every 5 minutes
  repeat_interval: 1h    # Repeat unresolved alerts hourly
  receiver: Default
```

### Current Receivers (Post-Migration)

**1. rootly-devops Receiver** ✅
* **Purpose:** Infrastructure errors requiring immediate attention
* **Matcher:** `severity = error`
* **Destination:** Rootly webhook
* **Service:** Infrastructure Monitoring - Prometheus
* **Alert Types:** HTTP status codes 4xx/5xx, SSL certificate expiration, HTTP slow requests

**2. rootly-argo-workflow Receiver** ✅
* **Purpose:** Application workflow failures
* **Matcher:** `severity = alert`
* **Alert Types:** Argo Workflow execution failures

### Inhibition Rules (Noise Reduction)

* Critical suppresses warning/info in same namespace
* Warning suppresses info in same namespace
* InfoInhibitor suppresses all info in namespace

---

## Rootly Integration

### AlertManager → Rootly Configuration

```yaml
receivers:
- name: rootly-devops
  webhook_configs:
  - url: 'https://webhooks.rootly.com/webhooks/incoming/alertmanager_webhooks/notify/...'
    send_resolved: true
    http_config:
      authorization:
        type: Bearer
        credentials_file: /etc/alertmanager/secrets/alertmanager-rootly-token/token
```

### Secret Management with ExternalSecrets

```yaml
apiVersion: external-secrets.io/v1beta1
kind: ExternalSecret
metadata:
  name: alertmanager-rootly-token
  namespace: monitoring
spec:
  refreshInterval: 1h
  secretStoreRef:
    name: aws-parameter-store
    kind: SecretStore
  data:
  - secretKey: token
    remoteRef:
      key: /ue/prod/ROOTLY_TOKEN  # AWS SSM parameter
```

### Rootly Services Created

1. **Infrastructure Monitoring - Prometheus** - `severity = error` alerts, Escalation: SRE 24/7 Coverage
2. **Application Monitoring - Argo Workflows** - `severity = alert` alerts

---

## Key Prometheus Concepts

### Metric Types

**Counter (Ever-Increasing)**
```promql
# Requests per second over last 5 minutes
rate(http_requests_total[5m])
```

**Gauge (Can Go Up or Down)**
```promql
# Average memory across all pods
avg(container_memory_usage_bytes)
```

**Histogram (Distributions)**
```promql
# 95th percentile request duration
histogram_quantile(0.95, rate(http_request_duration_seconds_bucket[5m]))
```

### PromQL Query Language

```promql
# Sum across all pods by pod
sum(rate(container_cpu_usage_seconds_total[5m])) by (pod)

# Average memory by namespace
avg(container_memory_usage_bytes) by (namespace)

# Error rate (5xx errors)
sum(rate(http_requests_total{status=~"5.."}[5m]))
```

---

## Exporters

### Node Exporter (Host Metrics)

DaemonSet on every node. Key metrics: `node_cpu_seconds_total`, `node_memory_MemAvailable_bytes`, `node_filesystem_avail_bytes`

### Kube State Metrics (K8s Object States)

Key metrics: `kube_pod_status_phase`, `kube_deployment_status_replicas`, `kube_pod_container_status_restarts_total`

### Blackbox Exporter (Active Probing)

HTTP/HTTPS/TCP/ICMP probes. Key metrics: `probe_success`, `probe_http_status_code`, `probe_ssl_earliest_cert_expiry`

---

## Querying Prometheus

### Accessing Prometheus

```shell
kubectl -n monitoring port-forward svc/prometheus-k8s 9090:9090
# Then open: http://localhost:9090
```

### Common Queries for Troubleshooting

```promql
# Top 10 CPU consumers
topk(10, sum(rate(container_cpu_usage_seconds_total[5m])) by (pod))

# Pods with restarts
kube_pod_container_status_restarts_total > 0

# Available disk space percentage
(node_filesystem_avail_bytes / node_filesystem_size_bytes) * 100

# All currently firing alerts
ALERTS{alertstate="firing"}
```

---

## Maintenance and Operations

### Updating Alert Rules

1. Edit PrometheusRule YAML file in `kustomize/shared/monitoring/base/prometheusrules/`
2. Commit changes to Git
3. ArgoCD auto-deploys
4. Prometheus automatically reloads rules

### Rotating Rootly Token

```shell
# Update AWS SSM Parameter
aws ssm put-parameter \
  --name "/ue/prod/ROOTLY_TOKEN" \
  --value "NEW_TOKEN_HERE" \
  --type "SecureString" \
  --overwrite

# Wait for ExternalSecret to sync (1 hour) or trigger manually:
kubectl -n monitoring annotate externalsecret alertmanager-rootly-token \
  force-sync="$(date +%s)"
```

---

## Repository Structure

```
configuration/
├── kustomize/shared/monitoring/
│   ├── base/
│   │   ├── prometheus/
│   │   │   ├── prometheus.yaml        ← Prometheus server config
│   │   │   └── service-monitor.yaml   ← What to scrape
│   │   ├── alertmanager/
│   │   │   ├── alertmanager-secret.yaml  ← Alert routing rules
│   │   │   └── externalsecret.yaml       ← Rootly token from SSM
│   │   └── prometheusrules/
│   │       ├── alertmanager-prometheusRule.yaml
│   │       ├── kubernetesControlPlane-prometheusRule.yaml
│   │       ├── nodeExporter-prometheusRule.yaml
│   │       └── ... (8 files total, 135 rules)
```

---

## Key Contacts

| Role | Name | Slack | Responsibility |
| --- | --- | --- | --- |
| **SRE Lead** | Aaron Henderson | @ahenderson | Prometheus config, AlertManager, Rootly integration |
| **SRE APAC** | Deepan | @deepan | APAC on-call, alert response |
| **SRE APAC** | Vatsal | @vatsal | APAC on-call, alert response |
| **Platform Manager** | Tomas Caraccia | @tcaraccia | Escalation, infrastructure decisions |
| **DevOps Lead** | Flavius Buzila | @flavius | Kubernetes infrastructure, Prometheus operator |

**Slack Channels:** #platform, #devs, #911

---

**Review Frequency:** Quarterly or after major infrastructure changes
**Next Review:** March 2026
**Related Epic:** [PE-427 - PagerDuty to Rootly Migration](https://g2crowd.atlassian.net/browse/PE-427)
