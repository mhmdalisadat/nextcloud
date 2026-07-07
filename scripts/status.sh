#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

load_env

echo "==> Stack services: $STACK_NAME"
docker stack services "$STACK_NAME" 2>/dev/null || {
  echo "Stack '$STACK_NAME' is not deployed."
  exit 1
}

echo ""
echo "==> Tasks"
docker stack ps "$STACK_NAME" --no-trunc | head -40

echo ""
echo "==> Postgres health"
DB_ID="$(docker ps --filter "name=${STACK_NAME}_db" --format '{{.ID}}' | head -1)"
if [[ -n "$DB_ID" ]]; then
  docker exec "$DB_ID" pg_isready -U "$POSTGRES_USER" -d "$POSTGRES_DB" || true
fi

echo ""
echo "==> Redis health"
REDIS_ID="$(docker ps --filter "name=${STACK_NAME}_redis" --format '{{.ID}}' | head -1)"
if [[ -n "$REDIS_ID" ]]; then
  docker exec "$REDIS_ID" sh -c 'redis-cli -a "$(cat /run/secrets/redis_password)" ping' 2>/dev/null || true
fi

echo ""
echo "==> Nextcloud app"
APP_ID="$(docker ps --filter "name=${STACK_NAME}_app" --format '{{.ID}}' | head -1)"
if [[ -n "$APP_ID" ]]; then
  docker exec "$APP_ID" curl -fsS -o /dev/null -w "HTTP %{http_code}\n" http://127.0.0.1/status.php || true
fi
