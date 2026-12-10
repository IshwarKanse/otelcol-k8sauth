# syntax=docker/dockerfile:1

# Builder stage: copies the whole repository and runs the OpenTelemetry
# Collector Builder (ocb) itself, so a build from a clean clone produces the
# binary without depending on a host-built `_build` directory. `make image`
# passes OCB_VERSION as a build arg from the Makefile, the single place that
# pins the ocb version, and always wins; the default below only keeps a bare
# `docker build .` working, and must be kept equal to the Makefile's
# OCB_VERSION.
#
# The stage itself runs on the build platform ($BUILDPLATFORM), never
# emulated: ocb is installed as a build-platform binary with a plain
# `go install`. Only the collector compile ocb runs internally is
# cross-compiled, in the separate RUN below that sets GOOS/GOARCH from
# TARGETOS/TARGETARCH for that one step. Setting them on the `go install`
# above instead would make it install a target-architecture ocb binary that
# the build platform could not exec.
FROM --platform=$BUILDPLATFORM golang:1.26 AS builder

ARG OCB_VERSION=v0.167.0
ARG TARGETOS
ARG TARGETARCH

WORKDIR /src
COPY . .

ENV CGO_ENABLED=0

RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    go install go.opentelemetry.io/collector/cmd/builder@${OCB_VERSION}

RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    GOOS=$TARGETOS GOARCH=$TARGETARCH builder \
    --config builder-config.yaml --skip-compilation=false

# Final stage: a minimal, non-root, distroless image with only the static
# binary ocb produced.
FROM gcr.io/distroless/static-debian12:nonroot

COPY --from=builder /src/_build/otelcol-k8sauth /otelcol-k8sauth

EXPOSE 4317 4318 13133

ENTRYPOINT ["/otelcol-k8sauth"]
