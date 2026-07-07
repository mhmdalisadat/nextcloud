#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

load_env
require_swarm_manager

if [[ ! -f "$STACK_FILE" ]]; then
  echo "Error: stack file not found: $STACK_FILE" >&2
  exit 1
fi

if [[ "${BUILD_IMAGE:-false}" == "true" ]]; then
  "$SCRIPT_DIR/build-image.sh"
fi

"$SCRIPT_DIR/bootstrap.sh"

echo "==> Deploying stack: $STACK_NAME"
echo "    file: $STACK_FILE"

set -a
# shellcheck disable=SC1090
[[ -f "$ENV_FILE" ]] && source "$ENV_FILE"
set +a

docker stack deploy --with-registry-auth -c "$STACK_FILE" "$STACK_NAME"

echo ""
echo "Waiting for services to start..."
sleep 20

docker stack services "$STACK_NAME"

echo ""
echo "Deploy complete. Check status: ./scripts/status.sh"
