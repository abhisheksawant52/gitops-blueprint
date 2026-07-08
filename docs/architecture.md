# Architecture

This blueprint implements the **app-of-apps** pattern with **Kustomize** bases
and overlays, managed by **ArgoCD**. Git is the single source of truth; ArgoCD
continuously reconciles the desired state in Git with the live cluster state.

## Layers

```text
Git repository (this repo)
        |
        v
bootstrap/app-of-apps.yaml   (root ArgoCD Application)
        |  watches apps/ recursively
        v
apps/dev/*.yaml  apps/prod/*.yaml   (child ArgoCD Applications)
        |  each points at one overlay path
        v
overlays/dev/<app>  overlays/prod/<app>   (Kustomize overlays)
        |  reference and patch
        v
base/<app>   (Kustomize bases: deployment, service, ingress, ...)
        |
        v
Kubernetes namespaces: demo-dev / demo-prod
```

## Components

| Layer          | Path                         | Purpose                                              |
| -------------- | ---------------------------- | ---------------------------------------------------- |
| Bootstrap      | `bootstrap/`                 | Root `Application` (app-of-apps) and `AppProject`.   |
| Child apps     | `apps/dev/`, `apps/prod/`    | One ArgoCD `Application` per app per environment.    |
| Bases          | `base/<app>/`                | Environment-agnostic manifests + `kustomization`.    |
| Overlays       | `overlays/<env>/<app>/`      | Env-specific patches, `namePrefix`, namespace.       |

## Applications

- **sample-web** — a frontend workload (container port `8080`, service on `80`).
- **sample-api** — a backend API (container port `8000`, service on `80`).
- **monitoring** — a Prometheus instance (port `9090`) scraping the two apps.

Each base ships a `Deployment`, `Service`, `Ingress`, `ConfigMap`,
`ServiceAccount`, `HorizontalPodAutoscaler`, and `NetworkPolicy`, all wired to
consistent `app.kubernetes.io/*` labels.

## Naming and namespaces

Overlays apply a `namePrefix` and a target namespace so the two environments
never collide:

| Environment | `namePrefix` | Namespace   | ArgoCD Application suffix |
| ----------- | ------------ | ----------- | ------------------------- |
| dev         | `dev-`       | `demo-dev`  | `-dev`                    |
| prod        | `prod-`      | `demo-prod` | `-prod`                   |

Kustomize's name-reference transformer keeps cross-references (for example an
HPA's `scaleTargetRef` or a ConfigMap mount) pointing at the prefixed names.

## Reconciliation and sync policy

- The root app-of-apps and dev child apps use `automated` sync with `prune` and
  `selfHeal` enabled for fast, hands-off iteration.
- prod child apps enable `prune` but disable `selfHeal`, so production changes
  are applied deliberately and drift is surfaced rather than silently corrected.

## Promotion flow (dev -> prod)

1. A change lands in a `base/<app>` manifest or a `overlays/dev/<app>` patch.
2. ArgoCD syncs it into `demo-dev`; validate behavior there.
3. Promote by making the equivalent change in `overlays/prod/<app>` (typically
   an image tag or configuration value) via a pull request.
4. On merge, ArgoCD renders `overlays/prod/<app>` and reconciles `demo-prod`.

Because both environments render from the same bases, promotion is a small,
reviewable diff rather than a full re-authoring of manifests.
