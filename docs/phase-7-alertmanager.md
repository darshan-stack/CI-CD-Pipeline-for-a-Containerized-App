# Phase 7 — Alertmanager notifications

## Included

- Prometheus forwards firing and resolved alerts to Alertmanager.
- Alertmanager groups alerts by name and service and sends webhook notifications.
- The webhook URL is read from a Kubernetes Secret mounted as a file, never embedded in the ConfigMap.
- Alertmanager runs non-root with a read-only root filesystem, dropped capabilities, RuntimeDefault seccomp, resource limits, and bounded ephemeral storage.
- Kind CI deploys Alertmanager and checks its readiness.

## Deploy

```bash
kubectl apply -k k8s/observability
kubectl -n containerflow rollout status deployment/alertmanager --timeout=180s
bash scripts/alertmanager-smoke-test.sh
```

## Configure a real notification destination

The committed Secret contains a deliberately invalid placeholder URL. It does not send notifications. Create or update the Secret locally with a real webhook URL; never commit the URL:

```bash
read -rsp "Webhook URL: " WEBHOOK_URL; echo
kubectl -n containerflow create secret generic alertmanager-webhook \
  --from-literal=webhook-url="$WEBHOOK_URL" \
  --dry-run=client -o yaml | kubectl apply -f -
unset WEBHOOK_URL
kubectl -n containerflow rollout restart deployment/alertmanager
kubectl -n containerflow rollout status deployment/alertmanager --timeout=180s
```

The endpoint must accept Prometheus Alertmanager webhook JSON. Use HTTPS and protect the receiver with authentication/network controls. Other integrations (Slack, email, PagerDuty) can replace the generic webhook receiver, with credentials supplied through Secrets or an external secret manager.

## Boundaries

Readiness proves Alertmanager is running, not that a real external destination is configured or reachable. Local storage is ephemeral. Configure persistent storage, backups, TLS ingress, service authentication, and HA clustering before production use. The sample has no external receiver credential.
