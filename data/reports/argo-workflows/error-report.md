🔴 Argo Workflow Errors — Today (March 31)

1. RBAC Denied — monitor-replication-lag (Tools cluster, 5 occurrences)

Workflow pods are being denied access to write task results:

User "system:serviceaccount:argo-workflows:default" cannot create resource
"workflowtaskresults.argoproj.io" in namespace "argo-workflows"
The service account is missing a ClusterRole/binding for workflowtaskresults. This would cause workflow steps to fail silently on the tools cluster.

2. Node Not Obtainable — monitor-replication-lag (Tools cluster, 2 occurrences)

Workflow scheduler can't find/assign a node for these workflows. Likely a capacity or taint/toleration issue on the tools cluster.

3. Nil Error Logging — Workflow Controller (Tools cluster, 32 occurrences)

Controller is logging nil errors as non-transient — looks like a code bug in the workflow controller version you're running. Noisy but likely not causing failures directly.

4. Missing Product Embedding (Production, 1 occurrence)

Missing product embedding for: Omnisient Data Collaboration Platform
This is in the personalization/Milvus pipeline — not strictly Argo itself, but surfaced via an Argo workflow pod on production.

5. Argo Server — gRPC ResourceExhausted / EOF (Both clusters, recurring)

Long-lived WatchWorkflows gRPC streams timing out after 30–53 minutes. This is normal — it's the UI's watch stream being reset. Not actionable.

6. review-automoderation Already Exists (Development, 05:29 UTC)

Create request failed: workflows.argoproj.io "review-automoderation" already exists
A cron trigger fired while a previous run was still alive in the CRD (not yet archived). Matches the 3 failed review-automoderation-parallel-* workflows we saw earlier from argo list.

TL;DR

The two things worth acting on today are the RBAC issue on tools (monitor-replication-lag can't write task results) and the review-automoderation duplicate creation on development. Everything else is noise or a pre-existing pipeline issue.