# RCA: Prometheus Alerting Outage - December 2024

**Incident ID:** PE-582
**Severity:** P0 (Production Outage)
**Date:** December 2024
**Author:** Aaron Henderson
**Reviewers:** Platform Team
**Status:** ✅ Resolved

---

## Executive Summary

Prometheus alerting was offline for **3+ days** in production, and prometheus-adapter was crashing for **64-71 days** across all clusters without detection. This incident exposed a critical gap in our "monitoring of monitoring" infrastructure, where our dead man's switch (Watchdog) alert was configured but routing to an empty receiver, creating a silent failure mode.

**Impact:**

* Complete loss of metrics collection and alerting in production for 3+ days
* HPA (Horizontal Pod Autoscaler) functionality degraded for 64-71 days
* `kubectl top` commands failing across all clusters
* No operational visibility during incident window

---

## Timeline of Failure

| Environment | Component | Duration Down | Root Cause |
| --- | --- | --- | --- |
| Production | Prometheus | 3+ days | Disk 100% full (100Gi PVC) |
| Production | prometheus-adapter | 64-71 days | Missing RBAC RoleBinding |
| Development | prometheus-adapter | 13-23 days | Missing RBAC RoleBinding |
| Development | Alertmanager | 13 days | Wrong ExternalSecret path |
| Tools | prometheus-adapter | 70-71 days | Missing RBAC RoleBinding |
| Tools | Alertmanager | 7+ days | Wrong ExternalSecret path |

---

## Root Cause Analysis

### 1. Immediate Technical Causes

#### Production Prometheus Disk Full

* **Issue:** PVC size of 100Gi was insufficient for 30-day retention
* **Utilization:** 100% (52.6GB of actual data, but inefficient storage)
* **Result:** Prometheus stopped accepting writes and became non-functional

#### Missing RBAC Permissions

* **Issue:** prometheus-adapter lacked RoleBinding to read `extension-apiserver-authentication` configmap in kube-system namespace
* **Result:** CrashLoopBackOff for 64-71 days across all clusters
* **Impact:** Metrics API unavailable, HPA unable to function

#### Wrong ExternalSecret Configuration

* **Issue:** Dev/Tools Alertmanager configured to fetch `/ue/prod/ROOTLY_TOKEN`
* **Expected:** Environment-specific paths
* **Result:** Init:0/1 pod failures preventing Alertmanager startup

### 2. Detection Failure - Why Wasn't This Noticed?

**THE CRITICAL PROBLEM:** The Watchdog "Dead Man's Switch" was misconfigured

```yaml
# From alertmanager-secret.yaml
receivers:
- name: Watchdog    # <-- EMPTY RECEIVER - GOES NOWHERE!
- name: Critical
- name: rootly-devops

routes:
- receiver: Watchdog
  matchers:
  - alertname = Watchdog
  repeat_interval: 5m
  continue: true
```

**What This Means:**

* Watchdog alert fires continuously every 5 minutes
* Routes to `Watchdog` receiver which sends **NO NOTIFICATIONS**
* Creates false confidence that monitoring is functional
* Classic "who watches the watchmen" problem

#### Additional Detection Gaps

| System | Configuration | Gap |
| --- | --- | --- |
| Uptime Kuma | [uptime.tools.g2.com](http://uptime.tools.g2.com) | Not monitoring Prometheus/Alertmanager endpoints |
| New Relic | Receives metrics via remote-write | No alert for "missing Prometheus heartbeat" |
| Rootly | Only receives alerts from Prometheus | Circular dependency - can't alert when Prometheus is down |
| PVC Monitoring | None | No alert for disk approaching capacity |
| Pod Health | Generic | CrashLoopBackOff in monitoring namespace not escalated |

---

## Why The SRE Team Didn't Notice

### 1. Silent Failure Mode

When Prometheus dies, **all alerts** that depend on it also die. This creates a completely silent failure:

* No alerts can fire when the alerting system is down
* No escalation to PagerDuty/Slack
* No notification of the failure

### 2. Watchdog Misconfiguration

The dead man's switch existed but was effectively disabled:

* Configured correctly to fire
* Routed to a receiver with no destinations
* Created illusion of monitoring health

### 3. No External Verification

No independent system was configured to detect Prometheus unavailability:

* Grafana dashboards showing "no data" could be dismissed as scrape issues
* New Relic ingestion doesn't validate completeness
* No synthetic monitoring checking /-/healthy endpoints

### 4. Non-Obvious Failures

* prometheus-adapter CrashLoopBackOff visible in `kubectl get pods` but:

    * Not in a primary application namespace
    * No proactive alert configured
    * Required manual inspection to discover

* HPA degradation may have gone unnoticed if traffic patterns didn't trigger scaling needs

---

## Immediate Fixes Applied

**PR:** [#2583](https://github.com/g2crowd/configuration/pull/2583)
**Engineer:** Flavius Buzila
**Deployed:** All clusters via ArgoCD
**Status:** ✅ Verified Healthy

| Fix | Environment | Status |
| --- | --- | --- |
| prometheus-adapter ClusterRole RBAC | All clusters | ✅ Deployed |
| Prometheus PVC 100Gi → 200Gi | Production | ✅ Deployed |
| Prometheus retention 30d → 15d | Dev/Tools | ✅ Deployed |
| Remove Rootly from dev/tools Alertmanager | Dev/Tools | ✅ Deployed |

### Verification Results

**All Clusters Now Healthy:**

* ✅ Prometheus running with disk usage < 30%
* ✅ prometheus-adapter pods healthy
* ✅ Metrics API functional (`kubectl top` working)
* ✅ Alertmanager 3/3 replicas running
* ✅ No CrashLoopBackOff pods in monitoring namespace

---

## Recommended Preventive Measures

### 🔴 TIER 1: IMMEDIATE (This Week)

#### 1. Configure Watchdog External Destination

**Priority:** P0
**Owner:** Platform
**Effort:** 1 hour

```yaml
# Update alertmanager-secret.yaml
receivers:
- name: Watchdog
  webhook_configs:
  - url: 'https://betteruptime.com/api/v1/heartbeat/YOUR_TOKEN'
    send_resolved: false
```

**Options for Dead Man's Switch Service:**

* Better Uptime (heartbeat monitoring) - **RECOMMENDED**
* Uptime Kuma (push monitors)
* [Healthchecks.io](http://Healthchecks.io) (cron/heartbeat monitoring)
* PagerDuty (heartbeat integration)

#### 2. Add Uptime Kuma Monitors

**Priority:** P0
**Owner:** Platform
**Effort:** 30 minutes

Add HTTP monitors for:

* `prometheus-k8s.monitoring.svc.cluster.local:9090/-/healthy`
* `alertmanager-main.monitoring.svc.cluster.local:9093/-/healthy`
* Grafana endpoint health
* Alert if any return non-200 or timeout

#### 3. Add New Relic Alert for Missing Metrics

**Priority:** P0
**Owner:** Platform
**Effort:** 30 minutes

```sql
-- Alert if no metrics received in 5 minutes
SELECT count(*) FROM Metric
WHERE prometheus_server = 'production'
SINCE 5 minutes ago
-- Alert if result < 1
```

### 🟡 TIER 2: SHORT-TERM (This Sprint)

#### 4. Add PVC Capacity Alert

**Priority:** P1
**Effort:** 1 hour

```yaml
- alert: PersistentVolumeFillingUp
  expr: |
    (kubelet_volume_stats_available_bytes{namespace="monitoring"}
    / kubelet_volume_stats_capacity_bytes{namespace="monitoring"}) < 0.15
  for: 5m
  labels:
    severity: critical
  annotations:
    summary: "PVC {{ $labels.persistentvolumeclaim }} is filling up"
    description: "PVC has less than 15% free space"
```

#### 5. Add Critical Monitoring Namespace Pod Alert

**Priority:** P1
**Effort:** 1 hour

```yaml
- alert: MonitoringPodCrashLooping
  expr: |
    max_over_time(kube_pod_container_status_waiting_reason{
      reason="CrashLoopBackOff",
      namespace="monitoring"
    }[5m]) > 0
  for: 15m
  labels:
    severity: critical
  annotations:
    summary: "Critical monitoring pod {{ $labels.pod }} is crash looping"
```

#### 6. Configure Critical Receiver with External Notification

**Priority:** P1
**Effort:** 1 hour

```yaml
- name: Critical
  pagerduty_configs:
  - routing_key: 'YOUR_PAGERDUTY_KEY'
    severity: critical
  slack_configs:
  - channel: '#platform-alerts'
    api_url: 'YOUR_SLACK_WEBHOOK'
```

### 🟢 TIER 3: LONG-TERM (Next Quarter)

#### 7. Implement Prometheus High Availability

**Priority:** P2
**Effort:** 1 sprint

**Options:**

* Deploy Thanos for HA query layer and long-term storage
* Run 2 Prometheus replicas with shared remote storage
* Implement Victoria Metrics cluster

#### 8. Create SRE Runbook for Weekly Health Verification

**Priority:** P2
**Effort:** 4 hours

**Weekly Manual Checks:**

* ✅ `kubectl top nodes` (verifies metrics API)
* ✅ Grafana dashboards loading correctly
* ✅ Uptime Kuma showing Prometheus healthy
* ✅ Check monitoring namespace pod health
* ✅ Review PVC capacity trends

#### 9. Add Secondary Metrics Sink

**Priority:** P3
**Effort:** 1 sprint

**Goal:** Independent observability that would detect Prometheus failure

**Options:**

* Coralogix as secondary sink
* Datadog agent deployment
* AWS CloudWatch integration

---

## Lessons Learned

### What Went Well ✅

* Incident response was swift once discovered
* Fixes were comprehensive and addressed all environments
* Good collaboration between Platform team members
* Infrastructure-as-code allowed rapid deployment

### What Didn't Go Well ❌

* **Detection took 3+ days for production outage**
* Watchdog was configured but not functional
* No external validation of monitoring health
* prometheus-adapter failures persisted for 64-71 days unnoticed
* PVC capacity not proactively monitored

### Key Insights 💡

1. **"Quis custodiet ipsos custodes?"** (Who watches the watchmen?)

    * Internal monitoring cannot be solely responsible for detecting its own failures
    * External validation is mandatory

2. **Silent Failures Are Dangerous**

    * When alerting dies, it can't alert about its own death
    * Need independent detection mechanisms

3. **The Watchdog Pattern Only Works If It Notifies**

    * Configuration without validation creates false confidence
    * Dead man's switches must have external destinations

4. **CrashLoopBackOff in Critical Namespaces Needs Visibility**

    * Monitoring namespace pods should have elevated alert priority
    * Generic pod health checks insufficient for critical infrastructure

5. **Storage Planning for Monitoring Is Critical**

    * Monitor the monitors' resource consumption
    * Proactive capacity planning prevents outages

---

## Action Items

| # | Action | Owner | Priority | Status | Due Date |
| --- | --- | --- | --- | --- | --- |
| 1 | Configure Watchdog external heartbeat | Platform Eng | P0 | 🔲 Open | Dec 20 |
| 2 | Add Uptime Kuma monitors for Prometheus/Alertmanager | Platform Eng | P0 | 🔲 Open | Dec 20 |
| 3 | Create New Relic alert for missing metrics | Platform Eng | P0 | 🔲 Open | Dec 20 |
| 4 | Add PVC capacity alert | Platform Eng | P1 | 🔲 Open | Dec 27 |
| 5 | Add monitoring namespace CrashLoopBackOff alert | Platform Eng | P1 | 🔲 Open | Dec 27 |
| 6 | Configure Critical receiver with PagerDuty/Slack | Platform Eng | P1 | 🔲 Open | Dec 27 |
| 7 | Create SRE monitoring health runbook | Platform Eng | P2 | 🔲 Open | Jan 10 |
| 8 | Evaluate Thanos/HA Prometheus architecture | Platform Eng | P2 | 🔲 Open | Q1 2025 |
| 9 | Implement secondary metrics sink (Coralogix) | Platform Eng | P3 | 🔲 Open | Q1 2025 |

---

## Related Documentation

* Jira Ticket: [PE-582](https://g2crowd.atlassian.net/browse/PE-582)
* PR: [#2583 - Fix Critical Monitoring Issues](https://github.com/g2crowd/configuration/pull/2583)
* Configuration Repo: `g2crowd/configuration/kustomize/shared/monitoring`
* Infrastructure Repo: `g2crowd/infrastructure/terraform/newrelic`

---

## Appendix A: Technical Details

### Prometheus Disk Usage Analysis

**Before Fix:**

```
Production: 52.6GB / 100GB (100% filesystem full due to inefficiency)
Development: 40.7GB / 100GB (77% - trending toward failure)
Tools: 30.9GB / 100GB (32%)
```

**After Fix:**

```
Production: 52.6GB / 200GB (27% - healthy)
Development: 40.7GB / 100GB (42% - 15d retention)
Tools: 30.9GB / 100GB (32% - 15d retention)
```

### RBAC Configuration Added

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: prometheus-adapter:system:auth-reader
rules:
- apiGroups: [""]
  resources: ["configmaps"]
  resourceNames: ["extension-apiserver-authentication"]
  verbs: ["get", "list", "watch"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: prometheus-adapter:system:auth-reader
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: prometheus-adapter:system:auth-reader
subjects:
- kind: ServiceAccount
  name: prometheus-adapter
  namespace: monitoring
```

---

**Document Version:** 1.0
**Last Updated:** December 19, 2024
**Next Review:** January 19, 2025