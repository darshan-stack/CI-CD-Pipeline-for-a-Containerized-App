# Phase 3 — Kubernetes delivery with Kind

## Scope

Deploy the ContainerFlow API and PostgreSQL to a local Kind cluster. This is a single-node learning environment, not a highly available production database platform.

## Components

- The `containerflow` namespace isolates project resources.
- PostgreSQL runs as a one-replica StatefulSet with a 1 GiB PVC and ClusterIP service.
- The API runs with two replicas behind a ClusterIP service.
- API pods run as UID/GID 10001, disable service-account token mounting, use RuntimeDefault seccomp, drop all Linux capabilities, disallow privilege escalation, and use a read-only root filesystem.
- Startup, liveness, and readiness probes are configured separately.
- CPU and memory requests/limits are set on both workloads.
- RollingUpdate uses `maxUnavailable: 0`.

## CI validation

Every pull request and push to `main` renders `k8s/base` with kubectl's Kustomize implementation and validates the rendered Kubernetes resources with kubeconform in strict mode against Kubernetes 1.31 schemas. A separate CI job creates a Kind cluster, builds and loads the application image, deploys PostgreSQL and the API, checks the API's non-root/read-only-root-filesystem settings, runs endpoint smoke tests, deliberately deploys a missing image, and verifies that rollout undo restores a healthy release. The GHCR image-delivery job depends on these checks.

## Local-only credentials warning

The PostgreSQL manifest contains a clearly marked demo password so the cluster can start without an external secret manager. It is not suitable for production or a shared cluster. Kubernetes Secret values are not automatically encrypted at rest; production clusters need encryption at rest and a proper secret manager.

## Deploy

Create a local cluster:

```bash
kind create cluster --name containerflow
kubectl cluster-info --context kind-containerflow
```

If the GHCR image is private, create an image pull secret and add `imagePullSecrets` to the API pod spec. Prefer making the package public for a portfolio demo; never commit a token.

Deploy with an immutable image reference:

```bash
bash scripts/deploy-kind.sh ghcr.io/darshan-stack/containerflow-api:sha-<full-commit-sha>
bash scripts/smoke-test.sh
```

For a local image build, run:

```bash
docker build -t containerflow-api:local .
kind load docker-image containerflow-api:local --name containerflow
bash scripts/deploy-kind.sh containerflow-api:local
bash scripts/smoke-test.sh
```

## Rollback

```bash
kubectl -n containerflow rollout history deployment/containerflow-api
kubectl -n containerflow rollout undo deployment/containerflow-api
kubectl -n containerflow rollout status deployment/containerflow-api
```

A rollout undo restores the prior pod template/image, but does not roll back database schema or data changes.

## Acceptance criteria

- [ ] Kind cluster is created locally.
- [ ] PostgreSQL StatefulSet becomes Ready and its PVC is Bound.
- [ ] API Deployment reaches 2/2 available replicas.
- [ ] Liveness, readiness, and version endpoints pass through the Service.
- [ ] API container runs as UID 10001 with a read-only root filesystem.
- [ ] Updating the image rolls out successfully.
- [ ] A deliberately bad image causes rollout failure and rollback restores the prior revision.

## Limitations

This phase uses a single PostgreSQL replica and local demo credentials. The PVC depends on the Kind default storage provisioner. No cloud resources are created.
