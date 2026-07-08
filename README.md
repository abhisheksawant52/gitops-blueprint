# gitops-blueprint

A reference GitOps repository blueprint: the **app-of-apps** pattern with
**Kustomize** bases and overlays, continuously delivered by **ArgoCD**.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![CI](https://github.com/abhisheksawant52/gitops-blueprint/actions/workflows/ci.yml/badge.svg)](https://github.com/abhisheksawant52/gitops-blueprint/actions/workflows/ci.yml)
[![ArgoCD](https://img.shields.io/badge/GitOps-ArgoCD-EF7B4D.svg)](https://argo-cd.readthedocs.io/)
[![Kustomize](https://img.shields.io/badge/Kustomize-3970E4.svg)](https://kustomize.io/)
[![Kubernetes](https://img.shields.io/badge/Kubernetes-1.27%2B-326CE5.svg)](https://kubernetes.io/)

## Overview

`gitops-blueprint` is a batteries-included starting point for teams adopting
GitOps on Kubernetes. Git is the single source of truth: every workload, its
configuration, and the ArgoCD wiring that deploys it live in this repository.
ArgoCD watches the repo and continuously reconciles the cluster to match it.

The repo demonstrates the **app-of-apps** pattern. A single root ArgoCD
`Application` (the "app-of-apps") points at the `apps/` directory and creates a
child `Application` for every workload in every environment. Each child app
renders a **Kustomize** overlay that layers environment-specific configuration
on top of a shared base. Adding a workload or an environment is a small,
reviewable pull request — no imperative `kubectl apply` and no snowflake
clusters.

It is aimed at platform and DevOps engineers who want a clean, opinionated
layout to copy from: consistent labels, least-privilege network policies,
non-root workloads, autoscaling, and a clear dev -> prod promotion flow.

## Architecture

```mermaid
flowchart TD
    Git["Git repository<br/>(gitops-blueprint)"] --> Root["ArgoCD root Application<br/>bootstrap/app-of-apps.yaml"]
    Root --> Apps["Child Applications<br/>apps/dev/*  apps/prod/*"]
    Apps --> Dev["Kustomize overlays<br/>overlays/dev/&lt;app&gt;"]
    Apps --> Prod["Kustomize overlays<br/>overlays/prod/&lt;app&gt;"]
    Dev --> Base["Kustomize bases<br/>base/&lt;app&gt;"]
    Prod --> Base
    Dev --> ClusterDev["Namespace: demo-dev"]
    Prod --> ClusterProd["Namespace: demo-prod"]
```

**Components**

- **bootstrap/** — the root `Application` (app-of-apps) and a scoped `AppProject`.
- **apps/** — child ArgoCD `Application` manifests, split into `dev/` and `prod/`.
- **base/** — Kustomize bases for `sample-web`, `sample-api`, and `monitoring`.
- **overlays/** — `dev` and `prod` overlays that patch and specialise the bases.
- **docs/** — architecture reference and a getting-started guide.

See [docs/architecture.md](docs/architecture.md) for the full breakdown.

## Features

- App-of-apps bootstrapping — apply two manifests and ArgoCD manages the rest.
- Kustomize base/overlay split with per-environment `namePrefix` and namespaces.
- Three sample workloads: a web frontend, a backend API, and a Prometheus
  monitoring instance.
- Complete manifests per app: `Deployment`, `Service`, `Ingress`, `ConfigMap`,
  `ServiceAccount`, `HorizontalPodAutoscaler`, and `NetworkPolicy`.
- Security defaults: non-root containers, read-only root filesystem, dropped
  capabilities, `seccompProfile: RuntimeDefault`, and least-privilege network
  policies.
- Distinct sync policies per environment (aggressive self-heal in dev, reviewed
  syncs in prod).
- CI that lints YAML and validates every kustomize overlay without needing a
  cluster.

## Tech Stack

- **Kubernetes** 1.27+
- **ArgoCD** (app-of-apps pattern, `AppProject` scoping)
- **Kustomize** (via `kubectl kustomize`)
- **Prometheus** (sample monitoring workload)
- **GitHub Actions** for CI, **yamllint** + **pre-commit** for hygiene

## Getting Started

### Prerequisites

- `kubectl` v1.27+ (bundles `kubectl kustomize`) or standalone `kustomize`
- A Kubernetes cluster with ArgoCD installed in the `argocd` namespace
- Optional: `yamllint`, `pre-commit`

### Validate locally (no cluster needed)

```bash
make install      # yamllint + pre-commit (optional)
make lint         # yamllint across the repo
make validate     # build every base and overlay
```

### Bootstrap the cluster

```bash
kubectl apply -n argocd -f bootstrap/project.yaml
kubectl apply -n argocd -f bootstrap/app-of-apps.yaml
kubectl get applications -n argocd
```

Full walkthrough: [docs/getting-started.md](docs/getting-started.md).

## Project Structure

```text
gitops-blueprint/
├── bootstrap/
│   ├── app-of-apps.yaml        # root ArgoCD Application
│   └── project.yaml            # ArgoCD AppProject
├── apps/
│   ├── dev/                    # child Applications -> overlays/dev/*
│   │   ├── sample-web.yaml
│   │   ├── sample-api.yaml
│   │   └── monitoring.yaml
│   └── prod/                   # child Applications -> overlays/prod/*
│       ├── sample-web.yaml
│       ├── sample-api.yaml
│       └── monitoring.yaml
├── base/                       # environment-agnostic manifests
│   ├── sample-web/
│   ├── sample-api/
│   └── monitoring/
├── overlays/
│   ├── dev/                    # dev patches + namePrefix + namespace
│   └── prod/                   # prod patches + namePrefix + namespace
├── docs/
│   ├── architecture.md
│   └── getting-started.md
├── Makefile
└── .github/workflows/ci.yml
```

## Configuration

Application configuration is delivered through per-app `ConfigMap`s in the base
and specialised in each overlay. Common keys:

| Key            | Where            | Description                         | dev     | prod    |
| -------------- | ---------------- | ----------------------------------- | ------- | ------- |
| `APP_ENV`      | ConfigMap        | Environment name injected into pods | `dev`   | `prod`  |
| `LOG_LEVEL`    | ConfigMap        | Log verbosity                       | `debug` | `info`  |
| `API_BASE_URL` | sample-web CM    | Backend service URL                 | `http://sample-api` | `http://sample-api` |
| replicas       | deployment patch | Initial pod count (HPA-managed)     | `1`     | `3`     |

Overlays also set the target namespace (`demo-dev` / `demo-prod`) and a
`namePrefix` (`dev-` / `prod-`) so environments never collide.

## Deployment

Deployment is fully GitOps-driven — you do not `kubectl apply` workloads by
hand. After the one-time bootstrap above, ArgoCD reconciles every child app:

- **dev** apps (`*-dev`) sync automatically with prune + self-heal into
  `demo-dev`.
- **prod** apps (`*-prod`) prune but disable self-heal; promote a change by
  editing the matching `overlays/prod/<app>` patch and merging a PR, then sync
  from the ArgoCD UI/CLI.

The dev -> prod promotion flow is documented in
[docs/architecture.md](docs/architecture.md).

## Contributing

Contributions are welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md) and
our [Code of Conduct](CODE_OF_CONDUCT.md). Run `make lint` and `make validate`
before opening a pull request.

## Security

Please report vulnerabilities as described in [SECURITY.md](SECURITY.md). Do not
open public issues for security reports.

## License

Released under the [MIT License](LICENSE).
