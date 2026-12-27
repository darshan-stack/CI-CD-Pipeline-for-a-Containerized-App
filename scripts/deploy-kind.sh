#!/usr/bin/env bash
set -euo pipefail
IMAGE="${1:-}"
if [[ -z "$IMAGE" ]]; then
  echo "Usage: scripts/deploy-kind.sh <immutable-image-reference>"
  exit 2
fi
command -v kubectl >/dev/null 2>&1 || { echo "kubectl is required." >&2; exit 1; }
kubectl apply -k k8s/base
kubectl -n containerflow rollout status statefulset/postgres --timeout=180s
kubectl -n containerflow set image deployment/containerflow-api api="$IMAGE"
kubectl -n containerflow rollout status deployment/containerflow-api --timeout=180s
kubectl -n containerflow get pods,services,pvc
