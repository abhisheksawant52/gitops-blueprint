# Changelog

All notable changes to this project are documented here. The format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and this project
adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-07-08

### Added

- App-of-apps bootstrap: root ArgoCD `Application` and scoped `AppProject`
  under `bootstrap/`.
- Child ArgoCD `Application` manifests under `apps/dev` and `apps/prod` for
  `sample-web`, `sample-api`, and `monitoring`.
- Kustomize bases under `base/` with deployment, service, ingress, configmap,
  serviceaccount, HPA, and network policy for each application.
- `dev` and `prod` overlays with environment-specific replicas, resources, and
  configuration, applying `namePrefix` and per-environment namespaces.
- Documentation: getting-started guide and architecture reference under `docs/`.
- Open-source project files: LICENSE (MIT), CONTRIBUTING, SECURITY,
  CODE_OF_CONDUCT.
- CI workflow (yamllint + kustomize validation), pre-commit hooks, issue and PR
  templates, CODEOWNERS, and Dependabot configuration.
