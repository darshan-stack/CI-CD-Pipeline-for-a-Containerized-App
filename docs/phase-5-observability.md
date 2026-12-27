# Phase 5 — Prometheus observability

## Scope

The API exposes Prometheus-compatible request metrics, and a local Prometheus deployment scrapes both API replicas through the Kubernetes Service. This phase establishes the metrics collection foundation. Grafana dashboards and alert rules are a follow-on step; no dashboard or alerting capability is claimed yet.

## Application metrics

- `containerflow_http_requests_total`: request count by HTTP method, registered route template, and response status.
- `containerflow_http_request_duration_seconds`: request latency histogram by method and route template.
- `/metrics`: Prometheus text exposition endpoint.

The instrumentation deliberately uses FastAPI route templates instead of raw request paths to avoid high-cardinality labels. Scrapes of `/metrics` are excluded from request instrumentation.

## Local Kubernetes deployment

The Prometheus resources are isolated in `k8s/observability`. Prometheus uses Kubernetes Pod discovery, restricted by a namespace-scoped read-only Role, so each API replica is scraped independently. The deployment has resource requests/limits, health probes, a read-only root filesystem, a non-root UID, dropped capabilities, and RuntimeDefault seccomp. A namespace-scoped Role grants read-only Pod discovery so Prometheus can scrape each replica separately; no cluster-wide permissions are required.

Apply and verify:

```bash
kubectl apply -k k8s/observability
kubectl -n containerflow rollout status deployment/prometheus --timeout=180s
bash scripts/observability-smoke-test.sh
```

The smoke test queries Prometheus and requires at least two healthy API target series, using Kubernetes Pod discovery and a namespace-scoped read-only Role. It needs Python 3 and kubectl.

Open the Prometheus UI:

```bash
kubectl -n containerflow port-forward service/prometheus 9090:9090
```

Then visit `http://localhost:9090` and try:

```promql
up{job="containerflow-api"}
sum(rate(containerflow_http_requests_total[5m])) by (route)
histogram_quantile(0.95, sum(rate(containerflow_http_request_duration_seconds_bucket[5m])) by (le, route))
```

## Storage and limitations

Prometheus uses an `emptyDir` volume with 24-hour retention. Metrics are lost when the Pod is recreated. This is suitable for local demonstration only, not durable production monitoring. The API currently exposes application-level HTTP metrics; host/container metrics, database metrics, persistent time-series storage, Grafana dashboards, alertmanager, and alert routing are not included in this phase.

## Acceptance criteria

- [ ] API `/metrics` returns Prometheus exposition text.
- [ ] Request counter and latency histogram are present.
- [ ] Prometheus becomes Ready in the Kind cluster.
- [ ] Prometheus reports both API targets as `up=1`.
- [ ] Prometheus storage and security limitations are documented.
