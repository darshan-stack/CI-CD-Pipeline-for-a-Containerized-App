#!/usr/bin/env bash
set -euo pipefail
NAMESPACE="${NAMESPACE:-containerflow}"
PORT="${ALERTMANAGER_LOCAL_PORT:-19093}"
LOG="/tmp/containerflow-alertmanager-port-forward.log"
kubectl -n "$NAMESPACE" rollout status deployment/alertmanager --timeout=180s
kubectl -n "$NAMESPACE" port-forward service/alertmanager "$PORT:9093" >"$LOG" 2>&1 &
PID=$!
cleanup() { kill "$PID" >/dev/null 2>&1 || true; }
trap cleanup EXIT
for _ in $(seq 1 45); do
  if ! kill -0 "$PID" >/dev/null 2>&1; then
    cat "$LOG" >&2
    exit 1
  fi
  if curl --fail --silent "http://127.0.0.1:$PORT/-/ready" >/tmp/containerflow-alertmanager-ready.txt; then
    cat /tmp/containerflow-alertmanager-ready.txt
    curl --fail --silent "http://127.0.0.1:$PORT/api/v2/status" | python -c 'import json,sys; d=json.load(sys.stdin); print("Alertmanager version:", d.get("versionInfo",{}).get("version","unknown"))'
    exit 0
  fi
  sleep 2
done
cat "$LOG" >&2
echo "Alertmanager did not become ready." >&2
exit 1
