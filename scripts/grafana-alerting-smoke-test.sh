#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="${NAMESPACE:-containerflow}"
PROM_PORT="${PROMETHEUS_LOCAL_PORT:-19090}"
GRAFANA_PORT="${GRAFANA_LOCAL_PORT:-13000}"
PROM_LOG="/tmp/containerflow-prometheus-alerts-port-forward.log"
GRAFANA_LOG="/tmp/containerflow-grafana-port-forward.log"

kubectl -n "$NAMESPACE" rollout status deployment/prometheus --timeout=180s
kubectl -n "$NAMESPACE" rollout status deployment/grafana --timeout=180s

kubectl -n "$NAMESPACE" port-forward service/prometheus "$PROM_PORT:9090" >"$PROM_LOG" 2>&1 &
PROM_PID=$!
kubectl -n "$NAMESPACE" port-forward service/grafana "$GRAFANA_PORT:3000" >"$GRAFANA_LOG" 2>&1 &
GRAFANA_PID=$!
cleanup() {
  kill "$PROM_PID" "$GRAFANA_PID" >/dev/null 2>&1 || true
}
trap cleanup EXIT

for _ in $(seq 1 45); do
  if ! kill -0 "$PROM_PID" >/dev/null 2>&1 || ! kill -0 "$GRAFANA_PID" >/dev/null 2>&1; then
    echo "A port-forward process exited unexpectedly." >&2
    cat "$PROM_LOG" "$GRAFANA_LOG" >&2
    exit 1
  fi
  if curl --fail --silent "http://127.0.0.1:$GRAFANA_PORT/api/health" >/tmp/containerflow-grafana-health.json     && curl --fail --silent "http://127.0.0.1:$PROM_PORT/api/v1/rules?type=alert" >/tmp/containerflow-alert-rules.json     && python -c 'import json; d=json.load(open("/tmp/containerflow-alert-rules.json")); groups=d.get("data",{}).get("groups",[]); alerts=[r for g in groups for r in g.get("rules",[]) if r.get("type")=="alerting"]; assert len(alerts)>=3, f"expected >=3 alert rules, got {len(alerts)}"; print("Loaded alert rules:", ", ".join(r["name"] for r in alerts))'; then
    echo "Grafana health:"
    cat /tmp/containerflow-grafana-health.json
    echo
    echo "Prometheus alert rules loaded successfully."
    exit 0
  fi
  sleep 2
done

echo "Grafana health or Prometheus alert-rule validation timed out." >&2
cat "$PROM_LOG" "$GRAFANA_LOG" >&2
exit 1
