# Multi-Line Log Handling

**Summary:** Multi-line log merging must happen at the collection/shipping layer. Coralogix parsing rules transform individual entries — they cannot merge them.

---

## Key Constraint

Coralogix ingests each log line as an independent entry. There is no built-in mechanism for the ingestion pipeline to detect that line 2 "belongs to" line 1 (e.g., a Java stack trace or a Ruby exception split across multiple lines). Parsing rules process entries one at a time — no stateful correlation.

---

## Our Log Collection Architecture

### Primary: OpenTelemetry Collector → Coralogix

All EC2-based Kubernetes workloads use a Helm-managed OTEL collector (`otel-integration` chart v0.0.158):

- **Agent DaemonSet** — one per node; collects pod stdout/stderr from the filesystem and receives OTLP/Jaeger/Zipcon/StatsD traces & metrics
- **Cluster Collector Deployment** — aggregates Kubernetes events and cluster-level metrics
- Ships directly to `coralogix.us` via the Coralogix exporter; credentials pulled from AWS SSM `/coralogix/private_key`
- Namespace → application name, deployment name → subsystem name in Coralogix

### Secondary: Fluent Bit → Kinesis Firehose → Coralogix

EKS Fargate only — Fargate cannot run a DaemonSet, so it uses AWS's built-in Fluent Bit sidecar. Logs route through a Kinesis Firehose delivery stream to Coralogix.

### Minor: Fluent Bit in Fission

RBAC is configured for a Fluent Bit DaemonSet in the Fission namespace — likely manages function logs separately.

---

## Multi-Line Merging — Already Partially Set Up

The OTEL Helm values already include `multilineConfigs` for Tonic's .NET stack traces:

```yaml
multilineConfigs:
  - namespaceName: tonic-structural
    containerName: tonic-worker
    firstEntryRegex: "^\\["   # Lines starting with [ begin a new log entry
    # Continuation lines (whitespace-prefixed) get merged into the previous entry
```

This merging happens **before** logs reach Coralogix — the collector assembles multi-line entries into a single unified record at collection time.

### Adding Multi-Line Merging for Another App

Add an entry to `helm/shared/coralogix/production/values.yaml` (and `development/values.yaml`):

```yaml
multilineConfigs:
  - namespaceName: <your-k8s-namespace>
    containerName: <your-container-name>
    firstEntryRegex: "<regex matching the first line of a new log entry>"
```

| Field | Description |
|-------|-------------|
| `namespaceName` | The Kubernetes namespace of your application |
| `containerName` | The container name within the pod |
| `firstEntryRegex` | Regex that matches the **first** line of a new log entry; all subsequent lines without a match are merged up into the previous entry |

ArgoCD auto-syncs on PR merge — no parsing rules involved, no manual deployment needed.

---

## Solutions for Multi-Line Log Correlation

### Option 1: Merge at the Agent/Shipper Layer (Recommended)

Fix it before logs ever reach Coralogix. This produces a single, unified log entry.

**OpenTelemetry Collector** (our primary path):
Use `multilineConfigs` in the Helm chart as described above.

**Fluent Bit** (our Fargate/Fission path):
Use the native `multiline` filter:

```ini
[FILTER]
    Name          multiline
    Match         *
    multiline.key log
    mode          partial_message  # or use a custom parser
```

**Filebeat:**
Use the built-in `multiline` configuration block in your Filebeat input definition.

### Option 2: Coralogix Unified Stack Trace (Stack Traces Only)

For stack traces specifically: tag individual lines with parsing rules (as the Tonic rule does), and the Coralogix UI will visually stitch them together via those tagged fields. The logs remain separate entries — this is a display-layer correlation, not true merging.

See the [Tonic Structural .NET Error Parsing rule](./parsing-rules.md) for a working example of this pattern.

### Option 3: Coralogix Correlation Alerts

Correlate events across log entries using shared fields (`jid`, `request_id`, `trace_id`) in alert logic. This does not merge logs — it detects patterns across multiple entries by joining on a common identifier.

---

## What Parsing Rules Can and Cannot Do

| Capability | Parsing Rules |
|------------|:---:|
| Transform/extract fields within a single log entry | ✅ |
| Parse structured content from unstructured text | ✅ |
| Add or remove metadata fields | ✅ |
| Block or allow log entries | ✅ |
| Stringify complex objects to prevent mapping explosions | ✅ |
| Combine multiple log lines into one entry | ❌ |
| Correlate logs across time (stateful processing) | ❌ |
| Detect that line N belongs to line N-1 | ❌ |

---

## What is Fluent Bit?

Fluent Bit is a lightweight, open-source log processor and forwarder. In Kubernetes it typically runs as a DaemonSet on every node and handles:

- **Collecting** — reads from files, systemd, container stdout/stderr
- **Parsing** — JSON, regex patterns, multiline merging
- **Filtering/transforming** — add/remove fields, modify records
- **Shipping** — forwards to Coralogix, Elasticsearch, S3, etc.

Its native multiline parser detects when a log spans multiple lines (e.g., a Java stack trace) and merges them into a single entry before shipping. Coralogix only ever sees one unified record.
