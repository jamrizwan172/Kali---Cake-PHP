#!/usr/bin/env bash
# Manual rollback to the image that was running before the last deployment,
# or to a specific one:   bash scripts/rollback.sh ghcr.io/owner/repo:<sha>
set -Eeuo pipefail

DEPLOY_DIR="${DEPLOY_DIR:-$HOME/student-management}"
PROJECT="student-management"
CONTAINER="student-management"
cd "$DEPLOY_DIR"

TARGET="${1:-$(cat .previous_image 2>/dev/null || true)}"
[ -n "$TARGET" ] || { echo "No target image given and no .previous_image found." >&2; exit 1; }

# Reuse the salt of the running container if not exported
if [ -z "${SECURITY_SALT:-}" ]; then
  SECURITY_SALT="$(docker inspect --format '{{range .Config.Env}}{{println .}}{{end}}' "$CONTAINER" | sed -n 's/^SECURITY_SALT=//p')"
fi
[ -n "$SECURITY_SALT" ] || { echo "SECURITY_SALT unknown - export it first." >&2; exit 1; }

if docker compose version >/dev/null 2>&1; then DC=(docker compose); else DC=(docker-compose); fi

export IMAGE="$TARGET" SECURITY_SALT APP_PORT="${APP_PORT:-8080}" APP_BIND="${APP_BIND:-127.0.0.1}"
echo ">> Rolling back to $TARGET"
"${DC[@]}" -p "$PROJECT" -f docker-compose.yml up -d
echo "$TARGET" > .current_image
