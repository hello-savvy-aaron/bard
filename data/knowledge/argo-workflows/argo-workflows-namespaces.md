$ cat << 'MARKDOWN'
# ArgoCD → Argo Workflows: Architecture & New Namespace Guide

## High-Level Mental Model

```
┌─────────────────────────────────────────────────────────────────┐
│                         GitHub (this repo)                       │
│                   kustomize/ + helm/ manifests                   │
└───────────────────────────────┬─────────────────────────────────┘
                                │  Git push / PR merge
                                ▼
┌─────────────────────────────────────────────────────────────────┐
│                    ArgoCD  (tools cluster)                        │
│                                                                   │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │  "argocd-apps" (the App of Apps)                        │    │
│  │  kustomize/DevOps/argocd-applications/                  │    │
│  │                                                         │    │
│  │  GDC/kustomization.yaml lists:                          │    │
│  │   → argo-reviews  (production.yaml)                     │    │
│  │   → argo-ds       (production.yaml)                     │    │
│  │   → argo-grid     (production.yaml)                     │    │
│  │   → grid-scoring  (development.yaml + production.yaml)  │    │
│  │   → ...29 more apps                                     │    │
│  └─────────────────────────────────────────────────────────┘    │
└──────────┬──────────────────────────────────────────────────────┘
           │  ArgoCD watches each Application resource
           │  and syncs its source path to the target cluster
           ▼
┌──────────────────────────────────────────────┐
│  Each ArgoCD Application does:                │
│                                               │
│  source:                                      │
│    path: kustomize/GDC/argo-reviews/          │
│           environments/production             │
│  destination:                                 │
│    cluster: prod-eks-cluster                  │
│    namespace: argo-reviews                    │
│  syncPolicy:                                  │
│    automated: prune + selfHeal                │
│    CreateNamespace=true  ◄── creates NS too   │
└──────────────────┬───────────────────────────┘
                   │  Kustomize build runs in ArgoCD
                   ▼
┌──────────────────────────────────────────────┐
│  Kustomize build output (what gets applied):  │
│                                               │
│  base/namespace.yaml        → Namespace       │
│  base/executor-role.yaml    → Role            │
│  base/executor-rolebinding  → RoleBinding     │
│  base/external-secrets.yaml → ExternalSecret  │
│  + any env-specific patches                   │
└──────────────────┬───────────────────────────┘
                   │  kubectl apply to target cluster
                   ▼
┌──────────────────────────────────────────────┐
│  Kubernetes Cluster (prod)                    │
│                                               │
│  Namespace: argo-reviews                      │
│  ├── Role: executor                           │
│  ├── RoleBinding: executor → default SA       │
│  ├── ExternalSecret: snowsql-pwd              │
│  └── ExternalSecret: slack-token             │
│                                               │
│  Argo Workflows controller picks up any       │
│  Workflow/CronWorkflow resources here         │
└──────────────────────────────────────────────┘
```

---

## The Two Layers of "Argo"

This is the most important thing to understand — there are **two distinct Argo layers**:

```
┌────────────────────────────────────────────────────────────┐
│  LAYER 1: Argo Workflows Platform  (shared infrastructure) │
│                                                            │
│  kustomize/shared/argo-workflows/                          │
│  Deploys the actual Argo Workflows controller + UI         │
│  Lives in namespace: argo-workflows                        │
│  Runs on: dev cluster, prod cluster, tools cluster         │
│                                                            │
│  Think of this as: the ENGINE                              │
└──────────────────────────┬─────────────────────────────────┘
                           │  Controller watches ALL namespaces
                           │  for Workflow/CronWorkflow resources
                           ▼
┌────────────────────────────────────────────────────────────┐
│  LAYER 2: Workflow Namespaces  (per-team / per-domain)     │
│                                                            │
│  kustomize/GDC/argo-reviews/      → ns: argo-reviews       │
│  kustomize/GDC/argo-ds/           → ns: argo-ds            │
│  kustomize/GDC/argo-grid/         → ns: argo-grid          │
│  kustomize/GDC/argo-grid-reports/ → ns: argo-grid-reports  │
│  kustomize/DevOps/argo-devops/    → ns: argo-devops        │
│                                                            │
│  Think of this as: the FUEL (workflows run on the engine)  │
└────────────────────────────────────────────────────────────┘
```

The Argo Workflows controller (Layer 1) has cluster-wide RBAC and automatically
picks up `Workflow`, `CronWorkflow`, and `WorkflowTemplate` resources deployed
into any of those namespaces.

---

## File Structure Deep Dive

```
kustomize/
├── DevOps/
│   └── argocd-applications/              ← ArgoCD Application manifests live here
│       ├── kustomization.yaml            ← Root app-of-apps (lists all domains)
│       ├── GDC/
│       │   ├── kustomization.yaml        ← Lists all GDC apps (29 entries)
│       │   ├── argo-reviews/
│       │   │   └── production.yaml       ← ArgoCD Application definition
│       │   ├── argo-ds/
│       │   │   └── production.yaml
│       │   └── grid-scoring/
│       │       ├── development.yaml      ← Has BOTH envs
│       │       └── production.yaml
│       └── shared/
│           └── argo-workflows/
│               ├── development.yaml      ← Platform itself, all 3 envs
│               ├── production.yaml
│               └── tools.yaml
│
└── GDC/                                  ← Actual k8s manifests live here
    └── argo-reviews/
        ├── base/
        │   ├── kustomization.yaml        ← Lists all base resources
        │   ├── namespace.yaml            ← kind: Namespace
        │   ├── executor-role.yaml        ← RBAC for workflow pods
        │   ├── executor-rolebinding.yaml
        │   └── external-secrets.yaml     ← Secrets from AWS SSM
        └── environments/
            └── production/
                └── kustomization.yaml    ← Just: resources: ../../base
```

---

## The Complete Flow, Step by Step

```
1. Engineer merges PR to main
        │
        ▼
2. ArgoCD polls GitHub every ~3min (or webhook triggers)
        │
        ▼
3. ArgoCD's root "argocd-apps" Application detects change
   (it watches kustomize/DevOps/argocd-applications/)
        │
        ▼
4. That builds the Kustomize tree → generates all child
   Application resources → applies them to the argocd namespace
        │
        ▼
5. Each child Application (e.g. argo-reviews-production) is
   now a live resource ArgoCD manages independently
        │
        ▼
6. argo-reviews-production App sees its source path changed
   → runs: kustomize build kustomize/GDC/argo-reviews/environments/production
        │
        ▼
7. Kustomize resolves: base/ files + env overlays/patches
   → produces final YAML: Namespace, Role, RoleBinding, ExternalSecrets
        │
        ▼
8. ArgoCD applies that YAML to the prod EKS cluster
   in namespace: argo-reviews
        │
        ▼
9. Namespace exists, RBAC is set, secrets are synced from SSM
        │
        ▼
10. Any CronWorkflow/WorkflowTemplate deployed to the argo-reviews
    namespace is executed by the Argo Workflows controller
    running in the argo-workflows namespace
```

---

## Current Environment State (Important Context)

All GDC argo workflow namespaces are **production-only** today:

| Namespace         | Dev | Prod | Tools |
|-------------------|:---:|:----:|:-----:|
| argo-workflows    | ✅  |  ✅  |  ✅   |  ← shared platform (the engine)
| argo-reviews      | ❌  |  ✅  |  ❌   |
| argo-ds           | ❌  |  ✅  |  ❌   |
| argo-grid         | ❌  |  ✅  |  ❌   |
| argo-grid-reports | ❌  |  ✅  |  ❌   |
| argo-devops       | ❌  |  ❌  |  ✅   |

The dev cluster already has the Argo Workflows controller running — it just has
no workflow namespaces registered against it yet.

---

## Adding a New Namespace in Dev Only

### What you'll create

```
kustomize/
├── GDC/
│   └── argo-my-new-workflow/             ← NEW directory
│       ├── base/
│       │   ├── kustomization.yaml
│       │   ├── namespace.yaml
│       │   ├── executor-role.yaml
│       │   ├── executor-rolebinding.yaml
│       │   └── external-secrets.yaml     (optional — only if you need SSM secrets)
│       └── environments/
│           └── development/              ← dev only, no production/ dir
│               └── kustomization.yaml
│
└── DevOps/
    └── argocd-applications/
        └── GDC/
            ├── kustomization.yaml        ← EDIT: add your new app here
            └── argo-my-new-workflow/     ← NEW directory
                └── development.yaml      ← ArgoCD Application (dev only)
```

---

### Step 1 — `base/namespace.yaml`

```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: argo-my-new-workflow
```

---

### Step 2 — `base/executor-role.yaml`

Required in every Argo workflow namespace — workflow pods need this to report
results back to the controller.

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: executor
rules:
- apiGroups:
  - argoproj.io
  resources:
  - workflowtaskresults
  verbs:
  - create
  - patch
```

---

### Step 3 — `base/executor-rolebinding.yaml`

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: executor
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: executor
subjects:
- kind: ServiceAccount
  name: default
```

---

### Step 4 — `base/kustomization.yaml`

```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
- namespace.yaml
- executor-role.yaml
- executor-rolebinding.yaml
# - external-secrets.yaml   ← uncomment if you need secrets from SSM
```

---

### Step 5 — `environments/development/kustomization.yaml`

```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
namespace: argo-my-new-workflow
resources:
- ../../base
```

That's the entire dev overlay — it just pins the namespace and inherits everything
from base. Add patches here if dev needs different resources/config.

---

### Step 6 — `argocd-applications/GDC/argo-my-new-workflow/development.yaml`

Copy the dev cluster server URL from an existing `development.yaml` in the same
directory (e.g. `grid-scoring/development.yaml`).

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: argo-my-new-workflow-development
  namespace: argocd
  labels:
    CostCenter: GDC
spec:
  project: default
  source:
    repoURL: https://github.com/g2crowd/configuration
    targetRevision: HEAD
    path: kustomize/GDC/argo-my-new-workflow/environments/development
    kustomize:
      namespace: argo-my-new-workflow
  destination:
    server: <DEV_CLUSTER_URL>        # ← copy from an existing development.yaml
    namespace: argo-my-new-workflow
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
      - Validate=false
      - CreateNamespace=true
      - PrunePropagationPolicy=foreground
      - PruneLast=true
      - RespectIgnoreDifferences=true
      - ApplyOutOfSyncOnly=true
    managedNamespaceMetadata:
      labels:
        app: argo-my-new-workflow
        CostCenter: GDC
      annotations:
        app: argo-my-new-workflow
        CostCenter: GDC
    retry:
      limit: 5
      backoff:
        duration: 5s
        factor: 2
        maxDuration: 3m
```

---

### Step 7 — Register in the parent kustomization

Edit `kustomize/DevOps/argocd-applications/GDC/kustomization.yaml`:

```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization

resources:
- ads-estimation
- argo-ds
- argo-grid
- argo-grid-reports
- argo-my-new-workflow    # ← ADD THIS (keep list alphabetical)
- argo-reviews
- categorization-v2
# ... rest unchanged
```

---

### Step 8 — Validate locally before opening a PR

```bash
# Validate the Kustomize build for your new namespace
kustomize build kustomize/GDC/argo-my-new-workflow/environments/development

# Validate the ArgoCD application layer includes your new app
kustomize build kustomize/DevOps/argocd-applications/GDC | grep -A5 "argo-my-new-workflow"
```

Both should complete with no errors. The README also recommends redirecting to a
file if you want to inspect the full output:

```bash
kustomize build kustomize/GDC/argo-my-new-workflow/environments/development >> /tmp/output.yaml
cat /tmp/output.yaml
```

---

### Step 9 — Open a PR

Once merged to `main`, ArgoCD will automatically:

1. Detect the new `Application` resource in `argocd-applications/GDC/`
2. Create `argo-my-new-workflow-development` as a live Application in ArgoCD
3. Sync → build the Kustomize tree → apply to the dev cluster
4. Namespace `argo-my-new-workflow` appears on dev with executor RBAC ready

**Nothing touches prod** — there's no `production.yaml` and no prod entry in any
kustomization, so ArgoCD never reconciles it to the prod cluster.

---

## Quick Reference

| What | Where |
|------|--------|
| ArgoCD Application definitions | `kustomize/DevOps/argocd-applications/{DOMAIN}/{APP}/` |
| Register a new app with ArgoCD | Edit `kustomize/DevOps/argocd-applications/{DOMAIN}/kustomization.yaml` |
| Namespace + RBAC manifests | `kustomize/GDC/{APP}/base/` |
| Dev environment overlay | `kustomize/GDC/{APP}/environments/development/kustomization.yaml` |
| Dev cluster server URL | Copy from any existing `development.yaml` in the same domain |
| Secrets from AWS SSM | `base/external-secrets.yaml` using `ClusterSecretStore: secretstore-aws-ssm` |
| CronWorkflows / WorkflowTemplates | `kustomize/GDC/{APP}/workflows/` — include in `base/kustomization.yaml` |
| Validate a build | `kustomize build kustomize/GDC/{APP}/environments/development` |
MARKDOWN

# ArgoCD → Argo Workflows: Architecture & New Namespace Guide

## High-Level Mental Model

```
┌─────────────────────────────────────────────────────────────────┐
│                         GitHub (this repo)                       │
│                   kustomize/ + helm/ manifests                   │
└───────────────────────────────┬─────────────────────────────────┘
                                │  Git push / PR merge
                                ▼
┌─────────────────────────────────────────────────────────────────┐
│                    ArgoCD  (tools cluster)                        │
│                                                                   │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │  "argocd-apps" (the App of Apps)                        │    │
│  │  kustomize/DevOps/argocd-applications/                  │    │
│  │                                                         │    │
│  │  GDC/kustomization.yaml lists:                          │    │
│  │   → argo-reviews  (production.yaml)                     │    │
│  │   → argo-ds       (production.yaml)                     │    │
│  │   → argo-grid     (production.yaml)                     │    │
│  │   → grid-scoring  (development.yaml + production.yaml)  │    │
│  │   → ...29 more apps                                     │    │
│  └─────────────────────────────────────────────────────────┘    │
└──────────┬──────────────────────────────────────────────────────┘
           │  ArgoCD watches each Application resource
           │  and syncs its source path to the target cluster
           ▼
┌──────────────────────────────────────────────┐
│  Each ArgoCD Application does:                │
│                                               │
│  source:                                      │
│    path: kustomize/GDC/argo-reviews/          │
│           environments/production             │
│  destination:                                 │
│    cluster: prod-eks-cluster                  │
│    namespace: argo-reviews                    │
│  syncPolicy:                                  │
│    automated: prune + selfHeal                │
│    CreateNamespace=true  ◄── creates NS too   │
└──────────────────┬───────────────────────────┘
                   │  Kustomize build runs in ArgoCD
                   ▼
┌──────────────────────────────────────────────┐
│  Kustomize build output (what gets applied):  │
│                                               │
│  base/namespace.yaml        → Namespace       │
│  base/executor-role.yaml    → Role            │
│  base/executor-rolebinding  → RoleBinding     │
│  base/external-secrets.yaml → ExternalSecret  │
│  + any env-specific patches                   │
└──────────────────┬───────────────────────────┘
                   │  kubectl apply to target cluster
                   ▼
┌──────────────────────────────────────────────┐
│  Kubernetes Cluster (prod)                    │
│                                               │
│  Namespace: argo-reviews                      │
│  ├── Role: executor                           │
│  ├── RoleBinding: executor → default SA       │
│  ├── ExternalSecret: snowsql-pwd              │
│  └── ExternalSecret: slack-token             │
│                                               │
│  Argo Workflows controller picks up any       │
│  Workflow/CronWorkflow resources here         │
└──────────────────────────────────────────────┘
```

---

## The Two Layers of "Argo"

This is the most important thing to understand — there are **two distinct Argo layers**:

```
┌────────────────────────────────────────────────────────────┐
│  LAYER 1: Argo Workflows Platform  (shared infrastructure) │
│                                                            │
│  kustomize/shared/argo-workflows/                          │
│  Deploys the actual Argo Workflows controller + UI         │
│  Lives in namespace: argo-workflows                        │
│  Runs on: dev cluster, prod cluster, tools cluster         │
│                                                            │
│  Think of this as: the ENGINE                              │
└──────────────────────────┬─────────────────────────────────┘
                           │  Controller watches ALL namespaces
                           │  for Workflow/CronWorkflow resources
                           ▼
┌────────────────────────────────────────────────────────────┐
│  LAYER 2: Workflow Namespaces  (per-team / per-domain)     │
│                                                            │
│  kustomize/GDC/argo-reviews/      → ns: argo-reviews       │
│  kustomize/GDC/argo-ds/           → ns: argo-ds            │
│  kustomize/GDC/argo-grid/         → ns: argo-grid          │
│  kustomize/GDC/argo-grid-reports/ → ns: argo-grid-reports  │
│  kustomize/DevOps/argo-devops/    → ns: argo-devops        │
│                                                            │
│  Think of this as: the FUEL (workflows run on the engine)  │
└────────────────────────────────────────────────────────────┘
```

The Argo Workflows controller (Layer 1) has cluster-wide RBAC and automatically
picks up `Workflow`, `CronWorkflow`, and `WorkflowTemplate` resources deployed
into any of those namespaces.

---

## File Structure Deep Dive

```
kustomize/
├── DevOps/
│   └── argocd-applications/              ← ArgoCD Application manifests live here
│       ├── kustomization.yaml            ← Root app-of-apps (lists all domains)
│       ├── GDC/
│       │   ├── kustomization.yaml        ← Lists all GDC apps (29 entries)
│       │   ├── argo-reviews/
│       │   │   └── production.yaml       ← ArgoCD Application definition
│       │   ├── argo-ds/
│       │   │   └── production.yaml
│       │   └── grid-scoring/
│       │       ├── development.yaml      ← Has BOTH envs
│       │       └── production.yaml
│       └── shared/
│           └── argo-workflows/
│               ├── development.yaml      ← Platform itself, all 3 envs
│               ├── production.yaml
│               └── tools.yaml
│
└── GDC/                                  ← Actual k8s manifests live here
    └── argo-reviews/
        ├── base/
        │   ├── kustomization.yaml        ← Lists all base resources
        │   ├── namespace.yaml            ← kind: Namespace
        │   ├── executor-role.yaml        ← RBAC for workflow pods
        │   ├── executor-rolebinding.yaml
        │   └── external-secrets.yaml     ← Secrets from AWS SSM
        └── environments/
            └── production/
                └── kustomization.yaml    ← Just: resources: ../../base
```

---

## The Complete Flow, Step by Step

```
1. Engineer merges PR to main
        │
        ▼
2. ArgoCD polls GitHub every ~3min (or webhook triggers)
        │
        ▼
3. ArgoCD's root "argocd-apps" Application detects change
   (it watches kustomize/DevOps/argocd-applications/)
        │
        ▼
4. That builds the Kustomize tree → generates all child
   Application resources → applies them to the argocd namespace
        │
        ▼
5. Each child Application (e.g. argo-reviews-production) is
   now a live resource ArgoCD manages independently
        │
        ▼
6. argo-reviews-production App sees its source path changed
   → runs: kustomize build kustomize/GDC/argo-reviews/environments/production
        │
        ▼
7. Kustomize resolves: base/ files + env overlays/patches
   → produces final YAML: Namespace, Role, RoleBinding, ExternalSecrets
        │
        ▼
8. ArgoCD applies that YAML to the prod EKS cluster
   in namespace: argo-reviews
        │
        ▼
9. Namespace exists, RBAC is set, secrets are synced from SSM
        │
        ▼
10. Any CronWorkflow/WorkflowTemplate deployed to the argo-reviews
    namespace is executed by the Argo Workflows controller
    running in the argo-workflows namespace
```

---

## Current Environment State (Important Context)

All GDC argo workflow namespaces are **production-only** today:

| Namespace         | Dev | Prod | Tools |
|-------------------|:---:|:----:|:-----:|
| argo-workflows    | ✅  |  ✅  |  ✅   |  ← shared platform (the engine)
| argo-reviews      | ❌  |  ✅  |  ❌   |
| argo-ds           | ❌  |  ✅  |  ❌   |
| argo-grid         | ❌  |  ✅  |  ❌   |
| argo-grid-reports | ❌  |  ✅  |  ❌   |
| argo-devops       | ❌  |  ❌  |  ✅   |

The dev cluster already has the Argo Workflows controller running — it just has
no workflow namespaces registered against it yet.

---

## Adding a New Namespace in Dev Only

### What you'll create

```
kustomize/
├── GDC/
│   └── argo-my-new-workflow/             ← NEW directory
│       ├── base/
│       │   ├── kustomization.yaml
│       │   ├── namespace.yaml
│       │   ├── executor-role.yaml
│       │   ├── executor-rolebinding.yaml
│       │   └── external-secrets.yaml     (optional — only if you need SSM secrets)
│       └── environments/
│           └── development/              ← dev only, no production/ dir
│               └── kustomization.yaml
│
└── DevOps/
    └── argocd-applications/
        └── GDC/
            ├── kustomization.yaml        ← EDIT: add your new app here
            └── argo-my-new-workflow/     ← NEW directory
                └── development.yaml      ← ArgoCD Application (dev only)
```

---

### Step 1 — `base/namespace.yaml`

```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: argo-my-new-workflow
```

---

### Step 2 — `base/executor-role.yaml`

Required in every Argo workflow namespace — workflow pods need this to report
results back to the controller.

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: executor
rules:
- apiGroups:
  - argoproj.io
  resources:
  - workflowtaskresults
  verbs:
  - create
  - patch
```

---

### Step 3 — `base/executor-rolebinding.yaml`

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: executor
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: executor
subjects:
- kind: ServiceAccount
  name: default
```

---

### Step 4 — `base/kustomization.yaml`

```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
- namespace.yaml
- executor-role.yaml
- executor-rolebinding.yaml
# - external-secrets.yaml   ← uncomment if you need secrets from SSM
```

---

### Step 5 — `environments/development/kustomization.yaml`

```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
namespace: argo-my-new-workflow
resources:
- ../../base
```

That's the entire dev overlay — it just pins the namespace and inherits everything
from base. Add patches here if dev needs different resources/config.

---

### Step 6 — `argocd-applications/GDC/argo-my-new-workflow/development.yaml`

Copy the dev cluster server URL from an existing `development.yaml` in the same
directory (e.g. `grid-scoring/development.yaml`).

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: argo-my-new-workflow-development
  namespace: argocd
  labels:
    CostCenter: GDC
spec:
  project: default
  source:
    repoURL: https://github.com/g2crowd/configuration
    targetRevision: HEAD
    path: kustomize/GDC/argo-my-new-workflow/environments/development
    kustomize:
      namespace: argo-my-new-workflow
  destination:
    server: <DEV_CLUSTER_URL>        # ← copy from an existing development.yaml
    namespace: argo-my-new-workflow
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
      - Validate=false
      - CreateNamespace=true
      - PrunePropagationPolicy=foreground
      - PruneLast=true
      - RespectIgnoreDifferences=true
      - ApplyOutOfSyncOnly=true
    managedNamespaceMetadata:
      labels:
        app: argo-my-new-workflow
        CostCenter: GDC
      annotations:
        app: argo-my-new-workflow
        CostCenter: GDC
    retry:
      limit: 5
      backoff:
        duration: 5s
        factor: 2
        maxDuration: 3m
```

---

### Step 7 — Register in the parent kustomization

Edit `kustomize/DevOps/argocd-applications/GDC/kustomization.yaml`:

```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization

resources:
- ads-estimation
- argo-ds
- argo-grid
- argo-grid-reports
- argo-my-new-workflow    # ← ADD THIS (keep list alphabetical)
- argo-reviews
- categorization-v2
# ... rest unchanged
```

---

### Step 8 — Validate locally before opening a PR

```bash
# Validate the Kustomize build for your new namespace
kustomize build kustomize/GDC/argo-my-new-workflow/environments/development

# Validate the ArgoCD application layer includes your new app
kustomize build kustomize/DevOps/argocd-applications/GDC | grep -A5 "argo-my-new-workflow"
```

Both should complete with no errors. The README also recommends redirecting to a
file if you want to inspect the full output:

```bash
kustomize build kustomize/GDC/argo-my-new-workflow/environments/development >> /tmp/output.yaml
cat /tmp/output.yaml
```

---

### Step 9 — Open a PR

Once merged to `main`, ArgoCD will automatically:

1. Detect the new `Application` resource in `argocd-applications/GDC/`
2. Create `argo-my-new-workflow-development` as a live Application in ArgoCD
3. Sync → build the Kustomize tree → apply to the dev cluster
4. Namespace `argo-my-new-workflow` appears on dev with executor RBAC ready

**Nothing touches prod** — there's no `production.yaml` and no prod entry in any
kustomization, so ArgoCD never reconciles it to the prod cluster.

---

## Quick Reference

| What | Where |
|------|--------|
| ArgoCD Application definitions | `kustomize/DevOps/argocd-applications/{DOMAIN}/{APP}/` |
| Register a new app with ArgoCD | Edit `kustomize/DevOps/argocd-applications/{DOMAIN}/kustomization.yaml` |
| Namespace + RBAC manifests | `kustomize/GDC/{APP}/base/` |
| Dev environment overlay | `kustomize/GDC/{APP}/environments/development/kustomization.yaml` |
| Dev cluster server URL | Copy from any existing `development.yaml` in the same domain |
| Secrets from AWS SSM | `base/external-secrets.yaml` using `ClusterSecretStore: secretstore-aws-ssm` |
| CronWorkflows / WorkflowTemplates | `kustomize/GDC/{APP}/workflows/` — include in `base/kustomization.yaml` |
| Validate a build | `kustomize build kustomize/GDC/{APP}/environments/development` |

