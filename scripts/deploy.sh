#!/usr/bin/env bash
# Deploys the given image with docker compose and rolls back if it is not healthy.
# Called by .github/workflows/cd.yml on the self-hosted runner, but can also be run by hand:
#   IMAGE=ghcr.io/you/repo:latest SECURITY_SALT=$(openssl rand -hex 32) bash scripts/deploy.sh
set -Eeuo pipefail

: "${IMAGE:?IMAGE is required (e.g. ghcr.io/owner/repo:sha)}"
: "${SECURITY_SALT:?SECURITY_SALT is required}"

DEPLOY_DIR="${DEPLOY_DIR:-$HOME/student-management}"
APP_PORT="${APP_PORT:-8080}"
APP_BIND="${APP_BIND:-127.0.0.1}"
DEBUG="${DEBUG:-false}"
PROJECT="student-management"
CONTAINER="student-management"
SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if docker compose version >/dev/null 2>&1; then
  DC=(docker compose)
elif command -v docker-compose >/dev/null 2>&1; then
  DC=(docker-compose)
else
  echo "Neither 'docker compose' nor 'docker-compose' found. Run scripts/setup-kali.sh first." >&2
  exit 1
fi

export IMAGE SECURITY_SALT APP_PORT APP_BIND DEBUG

mkdir -p "$DEPLOY_DIR"
cp "$SRC_DIR/docker-compose.yml" "$DEPLOY_DIR/docker-compose.yml"
cd "$DEPLOY_DIR"

compose() { "${DC[@]}" -p "$PROJECT" -f docker-compose.yml "$@"; }

wait_healthy() {
  local status="starting"
  for _ in $(seq 1 40); do
    status=$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' "$CONTAINER" 2>/dev/null || echo "missing")
    [ "$status" = "healthy" ] && return 0
    sleep 3
  done
  echo "Container status after waiting: $status" >&2
  return 1
}

if [ -n "${REGISTRY_TOKEN:-}" ]; then
  echo "$REGISTRY_TOKEN" | docker login ghcr.io -u "${REGISTRY_USER:-github}" --password-stdin
  trap 'docker logout ghcr.io >/dev/null 2>&1 || true' EXIT
fi

# Remember what is running now so we can roll back
PREVIOUS="$(docker inspect --format '{{.Config.Image}}' "$CONTAINER" 2>/dev/null || true)"
[ -n "$PREVIOUS" ] && echo "$PREVIOUS" > .previous_image

echo ">> Deploying $IMAGE (previous: ${PREVIOUS:-none})"
compose pull
compose up -d --remove-orphans

if wait_healthy; then
  echo ">> Deployment healthy: http://${APP_BIND}:${APP_PORT}/students"
  echo "$IMAGE" > .current_image
  docker image prune -f >/dev/null
  exit 0
fi

echo ">> Deployment FAILED. Container logs:" >&2
docker logs --tail 50 "$CONTAINER" >&2 || true

if [ -n "$PREVIOUS" ] && [ "$PREVIOUS" != "$IMAGE" ]; then
  echo ">> Rolling back to $PREVIOUS" >&2
  IMAGE="$PREVIOUS" compose up -d --remove-orphans
  if wait_healthy; then
    echo ">> Rollback succeeded" >&2
  else
    echo ">> Rollback ALSO failed - investigate manually" >&2
  fi
fi
exit 1
