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

## Planned milestones

1. **Application foundation:** FastAPI service, health/readiness endpoints, tests, Dockerfile, and local Compose environment.
2. **Continuous integration:** pull-request checks, test reports, and branch protection guidance.
3. **Image delivery:** multi-stage image build, vulnerability scanning, SBOM, and immutable registry publishing.
4. **Kubernetes delivery:** Kind cluster, manifests, probes, resource requests/limits, and rolling updates.
5. **Safe release:** deployment verification, failure simulation, and rollback.
6. **Hardening:** least privilege, secret handling, documentation, troubleshooting runbooks, and reproducibility checks.

## Local prerequisites

- Git
- Docker Engine or Docker Desktop with Compose v2
- Python 3.12+ for running tests outside containers

## Status

The repository starts as a clean project. Each milestone will add implementation and documented acceptance checks.