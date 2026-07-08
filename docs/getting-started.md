# Getting Started

This guide walks through validating the manifests locally and bootstrapping the
blueprint onto an ArgoCD-enabled cluster.

## Prerequisites

- `kubectl` v1.27+ (provides `kubectl kustomize`) or standalone `kustomize`.
- Access to a Kubernetes cluster with [ArgoCD](https://argo-cd.readthedocs.io/)
  installed in the `argocd` namespace.
- (Optional) `yamllint` and `pre-commit` for local linting.

## 1. Validate locally (no cluster required)

Render every overlay to make sure the kustomizations are internally consistent:

```bash
make validate        # builds all bases and overlays
make lint            # runs yamllint
kubectl kustomize overlays/dev
kubectl kustomize overlays/prod
```

To write rendered manifests to disk for inspection:

```bash
make render          # outputs to rendered/
```

## 2. Bootstrap ArgoCD (app-of-apps)

Apply the project and the root Application once. ArgoCD then discovers every
child Application under `apps/` on its own.

```bash
kubectl apply -n argocd -f bootstrap/project.yaml
kubectl apply -n argocd -f bootstrap/app-of-apps.yaml
```

Watch the applications reconcile:

```bash
kubectl get applications -n argocd
argocd app list           # if the argocd CLI is installed
```

The dev applications (`sample-web-dev`, `sample-api-dev`, `monitoring-dev`)
deploy into `demo-dev`; the prod applications deploy into `demo-prod`.

## 3. Make a change

1. Edit a base manifest under `base/<app>/` or a dev patch under
   `overlays/dev/<app>/`.
2. Run `make validate` and open a pull request.
3. Once merged, ArgoCD auto-syncs the dev environment.

## 4. Promote to production

Mirror the validated change into `overlays/prod/<app>/` (for example bump an
image tag in a patch), open a PR, and merge. ArgoCD reconciles `demo-prod`.
See [architecture.md](architecture.md) for the full promotion flow.

## Troubleshooting

- **Application `OutOfSync`** — run `argocd app diff <name>` to see the delta.
- **kustomize build fails** — re-run `make validate` locally; check that new
  resources are listed in the relevant `kustomization.yaml`.
- **prod not auto-syncing** — prod disables `selfHeal` by design; sync manually
  with `argocd app sync <name>-prod` after review.
