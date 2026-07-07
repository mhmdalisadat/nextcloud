#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

load_env
require_swarm_manager

echo "==> Removing stack: $STACK_NAME"
docker stack rm "$STACK_NAME" || true

echo "Waiting for stack removal..."
for _ in $(seq 1 30); do
  if ! docker stack services "$STACK_NAME" 2>/dev/null | grep -q .; then
    break
  fi
  sleep 2
done

if [[ "${REMOVE_RESOURCES:-false}" == "true" ]]; then
  echo "==> Removing Docker configs"
  for cfg in \
    "$REDIS_SESSION_CONFIG" \
    "$LDAP_CONF_CONFIG" \
    "$LDAP_CA_PEM_CONFIG" \
    "$LDAP_CA_CER_CONFIG"
  do
    docker config rm "$cfg" 2>/dev/null || true
  done

  echo "==> Removing secrets"
  for sec in \
    "$POSTGRES_PASSWORD_SECRET" \
    "$REDIS_PASSWORD_SECRET" \
    "$NEXTCLOUD_ADMIN_PASSWORD_SECRET"
  do
    docker secret rm "$sec" 2>/dev/null || true
  done

  echo "Note: named volumes (pgdata, redisdata, ncdata) are kept."
  echo "Remove manually: docker volume rm ${STACK_NAME}_pgdata ${STACK_NAME}_redisdata ${STACK_NAME}_ncdata"
else
  echo ""
  echo "Secrets and configs were kept."
  echo "To remove everything: REMOVE_RESOURCES=true ./scripts/remove.sh"
fi

echo "Done."
