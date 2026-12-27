# Phase 6 — Grafana dashboards and Prometheus alert rules

## What is included

- Grafana is deployed in the `containerflow` namespace with a Prometheus datasource provisioned automatically.
- The `ContainerFlow API Overview` dashboard is provisioned from source control.
- Prometheus loads three alert rules:
  - `ContainerFlowAPIUnavailable`: an API replica cannot be scraped for one minute.
  - `ContainerFlowHighServerErrorRate`: 5xx response ratio exceeds 5% for five minutes.
  - `ContainerFlowHighP95Latency`: p95 request latency exceeds one second for five minutes.
- The Grafana container uses a non-root UID, read-only root filesystem, dropped capabilities, RuntimeDefault seccomp, and bounded temporary/data volumes.
- CI checks the Grafana health endpoint and verifies Prometheus has loaded the alert rules.

## Local deployment

```bash
kubectl apply -k k8s/observability
kubectl -n containerflow rollout status deployment/prometheus --timeout=180s
kubectl -n containerflow rollout status deployment/grafana --timeout=180s
bash scripts/grafana-alerting-smoke-test.sh
```

Open Grafana:

```bash
kubectl -n containerflow port-forward service/grafana 3000:3000
```

Visit `http://localhost:3000`. The local demo credentials are `admin` / `containerflow-local-only`. This is a clearly marked local-only placeholder, not a production secret. Replace it with a Kubernetes Secret or external secret manager before any shared or production deployment. Anonymous access and self-service sign-up are disabled.

## Dashboard panels

The provisioned dashboard includes healthy API replica count, request rate by route, 5xx response rate, and p95 request latency.

## Alerting boundary

Prometheus evaluates the alert rules and exposes their state through its rules API. This phase does not deploy Alertmanager or configure email, chat, PagerDuty, or other notification receivers. An alert can become pending/firing in Prometheus, but no external notification is sent.

## Storage boundary

Grafana's local `emptyDir` and Prometheus's local `emptyDir` are ephemeral. This is a local demonstration configuration, not durable production observability. Configure persistent volumes, backup/restore, retention, authentication/authorization, TLS, and secret management before production use.

## Acceptance criteria

- [ ] Grafana becomes Ready.
- [ ] Grafana health API responds successfully.
- [ ] Prometheus datasource and dashboard are provisioned.
- [ ] Prometheus loads all three alert rules.
- [ ] No notification delivery is claimed without Alertmanager.
- [ ] Local-only credentials and ephemeral storage are documented.
