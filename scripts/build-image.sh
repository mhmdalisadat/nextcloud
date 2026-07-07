#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

load_env

IMAGE_NAME="${NEXTCLOUD_IMAGE:-nextcloud-swarm:34-apache}"
BASE_IMAGE="${NEXTCLOUD_BASE_IMAGE:-nextcloud:34-apache}"

echo "==> Building $IMAGE_NAME from docker/Dockerfile"
docker build \
  --build-arg "NEXTCLOUD_BASE=$BASE_IMAGE" \
  -t "$IMAGE_NAME" \
  "$ROOT_DIR/docker"

echo ""
echo "Set in .env: NEXTCLOUD_IMAGE=$IMAGE_NAME"
