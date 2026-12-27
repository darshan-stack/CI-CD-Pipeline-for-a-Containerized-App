# ContainerFlow

A hands-on CI/CD engineering project for a containerized FastAPI service.

## Project goal

Build and verify a reproducible delivery pipeline that tests application changes, builds and scans container images, publishes immutable image versions, deploys to Kubernetes, verifies rollout health, and supports safe rollback.

This repository is developed in small, testable milestones. A phase is not considered complete until its commands and acceptance checks have been run.

## Engineering principles

- Prefer explicit, reproducible steps over opaque automation.
- Use immutable image tags based on the Git commit SHA; never deploy `latest`.
- Fail the pipeline when tests, image validation, or security gates fail.
- Keep credentials out of source control and use least-privilege permissions.
- Separate application liveness from dependency readiness.
- Make deployment health and rollback observable.
- Start locally with Docker Compose and Kind; cloud infrastructure is optional and must be cost-controlled.

## Delivery milestones

1. **Application foundation:** FastAPI service, health/readiness endpoints, tests, Dockerfile, and local Compose environment.
2. **CI validation:** lint, unit tests, Compose integration, and Kubernetes manifest schema validation.
3. **Image delivery:** vulnerability scanning, SPDX SBOM, and immutable registry publishing.
4. **Kubernetes delivery:** Kind cluster, manifests, probes, resource requests/limits, and rolling updates.
5. **Safe release:** automated deployment verification, failure simulation, and rollback.
6. **Observability:** Prometheus metrics, Grafana dashboards, and alert rules.
7. **Notification routing:** Alertmanager with a Secret-backed generic webhook receiver.
8. **Supply-chain integrity:** keyless image signing and build provenance attestations.
9. **Production hardening:** persistent observability storage, externally provisioned credentials, and recovery/security guidance.

## Local prerequisites

- Git
- Docker Engine or Docker Desktop with Compose v2
- Python 3.12+ for running tests outside containers
- kubectl and Kind for local Kubernetes acceptance tests

## Current status

- **Phase 1:** complete; application, tests, hardened image, Compose integration, and CI passed.
- **Phase 2:** immutable GHCR image delivery, vulnerability scanning, and SPDX SBOM generation are implemented and main-branch publishing has passed.
- **Phase 3:** complete; local Kind deployment, PostgreSQL persistence, 2/2 API replicas, smoke tests, and failed-image rollback were verified.
- **Phase 4:** release automation is merged; local execution of the new release script remains to be verified.
- **Phase 5:** Prometheus instrumentation and Kubernetes scraping are merged; CI validation is tracked by the merge-triggered workflow.
- **Phase 6:** Grafana dashboard and Prometheus alert rules are merged; see [Phase 6](docs/phase-6-grafana-alerting.md).
- **Phase 7:** Alertmanager webhook routing is merged and CI-verified; configure a real webhook URL in the Kubernetes Secret before expecting external notifications; see [Phase 7](docs/phase-7-alertmanager.md).
- **Phase 8:** keyless Cosign image signing and SLSA build provenance are added to main-branch image delivery; main-branch signing verification is tracked by the release workflow.
- **Phase 9:** production Kustomize overlay adds durable monitoring PVCs, removes demo credentials, and documents external secret provisioning and recovery; see [Phase 9](docs/phase-9-production-hardening.md).

See [Phase 1](docs/phase-1.md), [Phase 2](docs/phase-2-image-delivery.md), [Phase 3](docs/phase-3-kubernetes.md), [Phase 4](docs/phase-4-safe-release.md), [Phase 5](docs/phase-5-observability.md), and [Phase 6](docs/phase-6-grafana-alerting.md), and [Phase 7](docs/phase-7-alertmanager.md), [Phase 8](docs/phase-8-image-signing-provenance.md), and [Phase 9](docs/phase-9-production-hardening.md).

## Container image

On a successful push to `main`, CI publishes:

```text
ghcr.io/darshan-stack/containerflow-api:sha-<full-commit-sha>
```

Pull requests build, generate an SBOM, and scan the image but do not publish it. Images are published only after unit tests, Compose integration, Kubernetes manifest validation, and the vulnerability scan pass. No mutable `latest` tag is used.
