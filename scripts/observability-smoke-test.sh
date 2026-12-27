#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="${NAMESPACE:-containerflow}"
LOCAL_PORT="${PROMETHEUS_LOCAL_PORT:-19090}"
LOG_FILE="/tmp/containerflow-prometheus-port-forward.log"

kubectl apply -k k8s/observability
kubectl -n "$NAMESPACE" rollout status deployment/prometheus --timeout=180s

kubectl -n "$NAMESPACE" port-forward service/prometheus "$LOCAL_PORT:9090" >"$LOG_FILE" 2>&1 &
PF_PID=$!
cleanup() {
  kill "$PF_PID" >/dev/null 2>&1 || true
}
trap cleanup EXIT

QUERY_URL="http://127.0.0.1:$LOCAL_PORT/api/v1/query?query=up%7Bjob%3D%22containerflow-api%22%7D"
for _ in $(seq 1 45); do
  if ! kill -0 "$PF_PID" >/dev/null 2>&1; then
    echo "Prometheus port-forward exited unexpectedly:" >&2
    cat "$LOG_FILE" >&2
    exit 1
  fi
  if python -c 'import json,sys,urllib.request; d=json.load(urllib.request.urlopen(sys.argv[1], timeout=2)); r=d.get("data",{}).get("result",[]); sys.exit(0 if len(r) >= 2 and all(float(x["value"][1]) == 1.0 for x in r) else 1)' "$QUERY_URL"; then
    echo "Prometheus is scraping both API replicas successfully:"
    python -c 'import json,sys,urllib.request; d=json.load(urllib.request.urlopen(sys.argv[1], timeout=2)); [print(x["metric"].get("instance"), "up="+x["value"][1]) for x in d["data"]["result"]]' "$QUERY_URL"
    exit 0
  fi
  sleep 2
done

echo "Prometheus did not report both API replicas as healthy targets." >&2
cat "$LOG_FILE" >&2
exit 1
