EXTENSION_DIR := extension/k8sauthextension
TOOLS_MODFILE := internal/tools/go.mod

OCB_VERSION ?= v0.167.0
CONTAINER_ENGINE ?= docker
IMAGE ?= otelcontribcol:latest
PLATFORM ?=

.PHONY: test
test:
	cd $(EXTENSION_DIR) && go test -race ./...

.PHONY: lint
lint:
	cd $(EXTENSION_DIR) && golangci-lint run ./...

.PHONY: generate
generate:
	cd $(EXTENSION_DIR) && go tool -modfile=$(TOOLS_MODFILE) mdatagen metadata.yaml

.PHONY: check-generated
check-generated: generate
	git diff --exit-code
	@dirty="$$(git status --porcelain -- $(EXTENSION_DIR))"; \
	if [ -n "$$dirty" ]; then \
		echo "generate left the working tree dirty:"; \
		echo "$$dirty"; \
		exit 1; \
	fi

.PHONY: otelcol
otelcol:
	go run go.opentelemetry.io/collector/cmd/builder@$(OCB_VERSION) --config builder-config.yaml --skip-compilation=false

.PHONY: image
image:
	$(CONTAINER_ENGINE) build $(if $(PLATFORM),--platform $(PLATFORM)) --build-arg OCB_VERSION=$(OCB_VERSION) -t $(IMAGE) .

.PHONY: e2e
e2e:
	cd $(EXTENSION_DIR) && go test -v -tags e2e -count=1 -timeout 20m ./...
