#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="containerflow"
LOCAL_PORT="${LOCAL_PORT:-18000}"
LOG_FILE="/tmp/containerflow-port-forward.log"

kubectl -n "$NAMESPACE" port-forward service/containerflow-api "$LOCAL_PORT:8000" >"$LOG_FILE" 2>&1 &
PF_PID=$!
cleanup() {
  kill "$PF_PID" >/dev/null 2>&1 || true
}
trap cleanup EXIT

READY=0
for _ in $(seq 1 30); do
  if curl --fail --silent "http://127.0.0.1:$LOCAL_PORT/health/ready" >/dev/null; then
    READY=1
    break
  fi
  if ! kill -0 "$PF_PID" >/dev/null 2>&1; then
    echo "kubectl port-forward exited unexpectedly:" >&2
    cat "$LOG_FILE" >&2
    exit 1
  fi
  sleep 1
done

if [[ "$READY" -ne 1 ]]; then
  echo "API readiness check timed out:" >&2
  cat "$LOG_FILE" >&2
  exit 1
fi

echo "Liveness:"
curl --fail --silent --show-error "http://127.0.0.1:$LOCAL_PORT/health/live"
echo
echo "Readiness:"
curl --fail --silent --show-error "http://127.0.0.1:$LOCAL_PORT/health/ready"
echo
echo "Version:"
curl --fail --silent --show-error "http://127.0.0.1:$LOCAL_PORT/version"
echo
echo "Prometheus metrics:"
METRICS="$(curl --fail --silent --show-error "http://127.0.0.1:$LOCAL_PORT/metrics")"
printf '%s\n' "$METRICS" | grep -m 1 '^# HELP containerflow_http_requests_total '
