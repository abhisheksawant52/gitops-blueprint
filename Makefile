.DEFAULT_GOAL := help

# Use `kubectl kustomize` so no extra binary is required. Override with:
#   make build KUSTOMIZE=kustomize
KUSTOMIZE ?= kubectl kustomize
OVERLAYS := overlays/dev overlays/prod
BASES := base/sample-web base/sample-api base/monitoring

.PHONY: help install lint build render test validate clean

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-12s\033[0m %s\n", $$1, $$2}'

install: ## Install local tooling (yamllint, pre-commit)
	python -m pip install --upgrade pip
	pip install yamllint pre-commit

lint: ## Lint all YAML with yamllint
	yamllint -c .yamllint .

build: ## Render every kustomize overlay to stdout
	@for o in $(OVERLAYS); do \
		echo "# ---- $$o ----"; \
		$(KUSTOMIZE) $$o; \
	done

render: ## Render overlays into the rendered/ directory
	@mkdir -p rendered
	@for o in $(OVERLAYS); do \
		name=$$(echo $$o | tr '/' '-'); \
		$(KUSTOMIZE) $$o > rendered/$$name.yaml; \
		echo "wrote rendered/$$name.yaml"; \
	done

validate: ## Ensure every base and overlay builds cleanly
	@for k in $(BASES) $(OVERLAYS); do \
		echo "validating $$k"; \
		$(KUSTOMIZE) $$k > /dev/null; \
	done
	@echo "all kustomizations build successfully"

test: lint validate ## Run lint + kustomize build validation

clean: ## Remove rendered artifacts
	rm -rf rendered
