#!/usr/bin/env bash
set -Eeuo pipefail

NAMESPACE="${NAMESPACE:-containerflow}"
CLUSTER_NAME="${CLUSTER_NAME:-containerflow}"
DEPLOYMENT="containerflow-api"
CONTAINER="api"
ROLLOUT_TIMEOUT="${ROLLOUT_TIMEOUT:-180s}"

for command in git docker kind kubectl; do
  command -v "$command" >/dev/null 2>&1 || {
    echo "Required command not found: $command" >&2
    exit 1
  }
done

if [[ -n "$(git status --porcelain)" ]]; then
  echo "Refusing release from a dirty worktree. Commit or stash changes first." >&2
  exit 1
fi

COMMIT_SHA="$(git rev-parse HEAD)"
IMAGE="containerflow-api:sha-${COMMIT_SHA}"

echo "Release commit: $COMMIT_SHA"
echo "Release image:  $IMAGE"

kubectl cluster-info --context "kind-$CLUSTER_NAME" >/dev/null
kubectl -n "$NAMESPACE" get deployment "$DEPLOYMENT" >/dev/null
kubectl -n "$NAMESPACE" rollout status statefulset/postgres --timeout="$ROLLOUT_TIMEOUT"

PREVIOUS_IMAGE="$(kubectl -n "$NAMESPACE" get deployment "$DEPLOYMENT" \
  -o jsonpath="{.spec.template.spec.containers[?(@.name==\"$CONTAINER\")].image}")"

if [[ -z "$PREVIOUS_IMAGE" || "$PREVIOUS_IMAGE" == *"REPLACE_WITH_SHA"* ]]; then
  echo "No known-good image is configured; refusing an automated rollback-dependent release." >&2
  exit 1
fi

echo "Previous image: $PREVIOUS_IMAGE"

docker build --pull --label "org.opencontainers.image.revision=$COMMIT_SHA" \
  --tag "$IMAGE" .
kind load docker-image "$IMAGE" --name "$CLUSTER_NAME"

kubectl -n "$NAMESPACE" set image "deployment/$DEPLOYMENT" "$CONTAINER=$IMAGE"

if ! kubectl -n "$NAMESPACE" rollout status "deployment/$DEPLOYMENT" --timeout="$ROLLOUT_TIMEOUT"; then
  echo "Release failed. Restoring previous Deployment revision..." >&2
  kubectl -n "$NAMESPACE" rollout undo "deployment/$DEPLOYMENT"
  kubectl -n "$NAMESPACE" rollout status "deployment/$DEPLOYMENT" --timeout="$ROLLOUT_TIMEOUT"
  bash scripts/smoke-test.sh
  echo "Rollback recovered the previous release. The attempted release failed." >&2
  exit 1
fi

bash scripts/smoke-test.sh
kubectl -n "$NAMESPACE" get deployment,pods
echo "Release completed: $IMAGE"
