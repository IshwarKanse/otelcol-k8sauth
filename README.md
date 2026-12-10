# otelcol-k8sauth

[![ci](https://github.com/IshwarKanse/otelcol-k8sauth/actions/workflows/ci.yaml/badge.svg)](https://github.com/IshwarKanse/otelcol-k8sauth/actions/workflows/ci.yaml)
[![e2e](https://github.com/IshwarKanse/otelcol-k8sauth/actions/workflows/e2e.yaml/badge.svg)](https://github.com/IshwarKanse/otelcol-k8sauth/actions/workflows/e2e.yaml)

This repository holds the `k8s_auth` extension for the OpenTelemetry
Collector: a server authenticator that checks a request's bearer token
against the Kubernetes TokenReview API, and optionally its access against
Kubernetes RBAC through a SubjectAccessReview. See
[`extension/k8sauthextension/README.md`](extension/k8sauthextension/README.md)
for what it does, how to configure it, and what it exposes. Its stability
level is development.

The extension runs on any Kubernetes cluster, OpenShift included, since it
only uses the TokenReview and SubjectAccessReview APIs.

## Module

```
github.com/IshwarKanse/otelcol-k8sauth/extension/k8sauthextension
```

Releases are tagged `extension/k8sauthextension/<version>` (Go's convention
for a module that lives in a subdirectory of the repository). The first one is
`v0.1.0`, built against collector v0.167.0. A distribution's ocb manifest adds
the extension with a `gomod` line naming the version:

```yaml
extensions:
  - gomod: github.com/IshwarKanse/otelcol-k8sauth/extension/k8sauthextension v0.1.0
```

[`builder-config.yaml`](builder-config.yaml) in this repository does not use a
release: it builds against the module in its own working tree with a
`replaces` entry, so an image always holds the code of the commit it is built
from.

## Building

This repository builds against OpenTelemetry Collector v0.167.0. The image is
not a distribution of its own: it is built with the
[OpenTelemetry Collector Builder](https://github.com/open-telemetry/opentelemetry-collector/tree/main/cmd/builder)
(ocb) from upstream components plus this module, as listed in
[`builder-config.yaml`](builder-config.yaml).

Build the collector binary, written to `_build/otelcol-k8sauth`:

```bash
make otelcol
```

Build the collector image (`make image` builds for the host's architecture by
default; cross-build with `PLATFORM`, for example `PLATFORM=linux/amd64 make
image`):

```bash
make image
```

## Trying it

[`examples/gateway.yaml`](examples/gateway.yaml) is a minimal gateway
configuration: an OTLP gRPC/HTTP receiver that authenticates every request
with the `k8s_auth` extension before forwarding it. It has no TLS, so it is
for trying the extension out only: a real gateway should serve TLS on its
receiver, see
[Receiver TLS](extension/k8sauthextension/README.md#receiver-tls) in the
module README.

It is meant to run as a pod in the cluster it authenticates against, since by
default the extension uses the pod's own service account to reach the
Kubernetes API server; that service account needs the `system:auth-delegator`
ClusterRole binding, see
[Permissions](extension/k8sauthextension/README.md#permissions). To try it
outside a cluster instead, set `auth_type: kubeConfig`, see the module
README's [Settings](extension/k8sauthextension/README.md#settings) table.

`make otelcol` followed by
`./_build/otelcol-k8sauth validate --config examples/gateway.yaml` checks that
the example's configuration is valid.

## Testing

Unit tests and lint (`make lint` needs
[golangci-lint](https://golangci-lint.run/) v2; CI pins v2.16.0):

```bash
make test
make lint
```

`make check-generated` checks that the mdatagen output
([`extension/k8sauthextension/README.md`](extension/k8sauthextension/README.md)
and the generated Go files) is up to date with
[`metadata.yaml`](extension/k8sauthextension/metadata.yaml).

End-to-end tests run the extension against a real Kubernetes cluster with
`kind`, through `make e2e`. See
[`extension/k8sauthextension/testdata/e2e/README.md`](extension/k8sauthextension/testdata/e2e/README.md)
for what they cover and how to run them.

## Status and plan

This repository exists so the `k8s_auth` extension can be proposed to
[`opentelemetry-collector-contrib`](https://github.com/open-telemetry/opentelemetry-collector-contrib)
under contrib's
[new-component process](https://github.com/open-telemetry/opentelemetry-collector-contrib/blob/main/docs/new-components.md):
the component lives here as a standalone Go module first, then an issue
proposes it to contrib, which needs a sponsor (an approver or maintainer) and
code owners. No such issue exists yet.

## License

[Apache-2.0](LICENSE)
