# Phase 9 — Production hardening

## Production overlay

The local overlays remain convenient for Kind demonstrations. The production overlay is rendered with:

```bash
kubectl kustomize k8s/production
```

It combines the application and observability resources, replaces ephemeral monitoring data volumes with PVCs, increases Prometheus retention to 15 days, and removes the demo PostgreSQL and Alertmanager Secret objects. PostgreSQL continues to use its StatefulSet volume claim template.

The overlay expects a StorageClass capable of provisioning ReadWriteOnce volumes. Review capacity, performance, reclaim policy, encryption-at-rest, snapshots, and restore procedures for your Kubernetes provider before applying it.

## Supply credentials outside Git

Create the required Secrets through your approved secret manager or deployment process. Do not commit real credentials or apply the local demo Secret manifests to production.

```bash
kubectl -n containerflow create secret generic postgres-credentials \
  --from-literal=POSTGRES_DB='containerflow' \
  --from-literal=POSTGRES_USER='containerflow' \
  --from-literal=POSTGRES_PASSWORD="$POSTGRES_PASSWORD"

kubectl -n containerflow create secret generic alertmanager-webhook \
  --from-literal=webhook-url="$ALERTMANAGER_WEBHOOK_URL"

kubectl -n containerflow create secret generic grafana-admin-credentials \
  --from-literal=admin-password="$GRAFANA_ADMIN_PASSWORD"
```

Populate the three environment variables from a secure secret manager immediately before running the commands. Avoid shell tracing and do not store values in shell history.

## Apply and verify

After the namespace and required Secrets exist:

```bash
kubectl apply -k k8s/production
kubectl -n containerflow rollout status statefulset/postgres --timeout=300s
kubectl -n containerflow rollout status deployment/containerflow-api --timeout=300s
kubectl -n containerflow rollout status deployment/prometheus --timeout=300s
kubectl -n containerflow rollout status deployment/grafana --timeout=300s
kubectl -n containerflow rollout status deployment/alertmanager --timeout=300s
kubectl -n containerflow get pods,pvc
```

The base API image is intentionally a placeholder. Set the API Deployment image to a verified immutable GHCR tag or digest before production rollout. Prefer deploying by digest after verifying its Cosign signature and GitHub provenance.

## Persistence, backup, and recovery

PVCs provide persistence across pod replacement, not backup or disaster recovery. Configure scheduled volume/database backups, encryption, retention, off-cluster copies, and periodic restore tests. For PostgreSQL, use database-aware backups (for example, pg_dump plus WAL/PITR where supported) rather than relying only on a filesystem snapshot. Back up Grafana dashboards/configuration through source-controlled provisioning; back up Alertmanager state only if required by the selected operational model.

Document the StorageClass and PVC mapping, recovery-point objective (RPO), recovery-time objective (RTO), and restore owner for the target environment. No cloud resources or paid storage are created by this repository.

## Security boundaries

- Kubernetes Secret objects are base64-encoded, not encrypted by default. Enable encryption at rest for the cluster datastore and restrict RBAC access.
- Prefer an external secret manager or an operator such as External Secrets in a real cluster; the commands above are a bootstrap example, not a rotation system.
- Keep Grafana signup and anonymous access disabled. Rotate the admin password and use an identity provider for production access.
- Restrict network exposure with private Services, ingress authentication/TLS, and cluster-level NetworkPolicies appropriate to the CNI.
- Verify image signatures and provenance before deployment. Admission enforcement is a separate control and is not enabled by this overlay.
- Validate resource requests/limits and PVC sizes against actual load and provider capacity.

## Acceptance checks

- [ ] Production Kustomize overlay renders and passes strict Kubernetes schema validation.
- [ ] Monitoring components mount PVCs instead of emptyDir for persistent data.
- [ ] Demo PostgreSQL and Alertmanager Secrets are absent from the production render.
- [ ] Grafana password is sourced from an externally provisioned Secret.
- [ ] A real environment provisions the required Secrets and StorageClass.
- [ ] Backup and restore procedures are tested in the target environment.
