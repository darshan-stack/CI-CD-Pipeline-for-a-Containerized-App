#!/usr/bin/env bash
set -euo pipefail
NAMESPACE="containerflow"
LOCAL_PORT="${LOCAL_PORT:-18000}"
kubectl -n "$NAMESPACE" port-forward service/containerflow-api "$LOCAL_PORT:8000" >/tmp/containerflow-port-forward.log 2>&1 &
PF_PID=$!
cleanup() { kill "$PF_PID" >/dev/null 2>&1 || true; }
trap cleanup EXIT
for _ in $(seq 1 20); do
  if curl --fail --silent "http://127.0.0.1:$LOCAL_PORT/health/ready" >/dev/null; then
    break
  fi
  sleep 1
done
curl --fail --silent "http://127.0.0.1:$LOCAL_PORT/health/live"
curl --fail --silent "http://127.0.0.1:$LOCAL_PORT/health/ready"
curl --fail --silent "http://127.0.0.1:$LOCAL_PORT/version"
echo
