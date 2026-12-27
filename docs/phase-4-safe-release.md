# Phase 4 — Safe local release automation

## Goal

Provide a repeatable release command for the existing local Kind cluster. The release is tied to the full Git commit SHA, uses a locally built image loaded into Kind, verifies the rollout and service endpoints, and automatically restores the previous Deployment revision if the new release does not become healthy.

This is a local release workflow, not a cloud deployment. It does not require registry credentials or create paid infrastructure.

## Preconditions

- Docker, Kind, kubectl, and Git are installed.
- The Kind cluster is named `containerflow` (override with `CLUSTER_NAME`).
- Namespace `containerflow`, PostgreSQL StatefulSet, and API Deployment already exist.
- The current API Deployment has a known-good image so rollback has a valid target.
- The Git worktree is clean. Commit or stash changes before releasing.

## Release

From the repository root:

```bash
bash scripts/release-kind.sh
```

The script:
1. Checks required tools, clean Git state, Kind context, and existing workloads.
2. Waits for PostgreSQL to become ready.
3. Builds `containerflow-api:sha-<full-commit-sha>`.
4. Loads that image into the local Kind cluster.
5. Updates only the API container image.
6. Waits for the Deployment rollout and runs endpoint smoke tests.
7. If rollout fails, runs `kubectl rollout undo`, waits for recovery, and re-runs smoke tests.

The script exits non-zero when the attempted release fails, even if rollback succeeds. This makes failure visible to a calling shell or automation system.

## Configuration

Optional environment variables:

| Variable | Default | Purpose |
|---|---|---|
| `NAMESPACE` | `containerflow` | Kubernetes namespace |
| `CLUSTER_NAME` | `containerflow` | Kind cluster name |
| `ROLLOUT_TIMEOUT` | `180s` | Maximum wait for database and API rollout |

Example:

```bash
CLUSTER_NAME=containerflow ROLLOUT_TIMEOUT=240s bash scripts/release-kind.sh
```

## Operational notes

- Full commit SHA tags are immutable by convention and make the release traceable to source.
- The image is built locally and loaded into Kind; GHCR publishing remains a separate Phase 2 registry authorization issue.
- The script deliberately refuses a dirty worktree so the image corresponds to the reported commit.
- Rollback restores the previous Pod template. It does not reverse database schema or data changes.
- A successful rollback does not turn a failed release into success: the script exits with status 1 after reporting recovery.
- This workflow is intended for a single-node development cluster, not a production Kubernetes control plane.

## Acceptance criteria

- [ ] Clean Git worktree and existing healthy deployment are required.
- [ ] Release image is tagged with the full commit SHA.
- [ ] Image is loaded into Kind without using a mutable `latest` tag.
- [ ] Successful release reaches 2/2 API replicas and passes smoke tests.
- [ ] Failed rollout automatically rolls back and passes smoke tests on the restored revision.
- [ ] Failed release returns a non-zero exit status.
