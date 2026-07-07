#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="${ENV_FILE:-$ROOT_DIR/.env}"

load_env() {
  if [[ -f "$ENV_FILE" ]]; then
    set -a
    # shellcheck disable=SC1090
    source "$ENV_FILE"
    set +a
  fi

  STACK_NAME="${STACK_NAME:-nextcloud}"
  STACK_FILE="${STACK_FILE:-docker-stack.yml}"
  POSTGRES_DB="${POSTGRES_DB:-nextcloud}"
  POSTGRES_USER="${POSTGRES_USER:-nextcloud}"
  POSTGRES_PASSWORD_SECRET="${POSTGRES_PASSWORD_SECRET:-nextcloud_postgres_password}"
  REDIS_PASSWORD_SECRET="${REDIS_PASSWORD_SECRET:-nextcloud_redis_password}"
  NEXTCLOUD_ADMIN_PASSWORD_SECRET="${NEXTCLOUD_ADMIN_PASSWORD_SECRET:-nextcloud_admin_password}"
  REDIS_SESSION_CONFIG="${REDIS_SESSION_CONFIG:-nextcloud_redis_session_ini}"
  LDAP_CONF_CONFIG="${LDAP_CONF_CONFIG:-nextcloud_ldap_conf}"
  LDAP_CA_PEM_CONFIG="${LDAP_CA_PEM_CONFIG:-nextcloud_ldap_ca_pem}"
  LDAP_CA_CER_CONFIG="${LDAP_CA_CER_CONFIG:-nextcloud_ldap_ca_cer}"

  if [[ "$STACK_FILE" != /* ]]; then
    STACK_FILE="$ROOT_DIR/$STACK_FILE"
  fi
}

require_swarm_manager() {
  if ! docker info --format '{{.Swarm.LocalNodeState}}' 2>/dev/null | grep -qE 'manager|active'; then
    echo "Error: this host must be a Docker Swarm manager." >&2
    exit 1
  fi
}

generate_password() {
  openssl rand -base64 24 | tr -d '/+=' | head -c 24
}

ensure_secret() {
  local name="$1"
  local value="$2"
  local label="$3"

  if docker secret inspect "$name" >/dev/null 2>&1; then
    echo "  secret exists: $name"
    return 0
  fi

  if [[ -z "$value" ]]; then
    value="$(generate_password)"
    echo ""
    echo "  Generated $label (save this — shown only once):"
    echo "  $value"
    echo ""
  fi

  printf '%s' "$value" | docker secret create "$name" - >/dev/null
  echo "  created secret: $name"
}

recreate_config() {
  local name="$1"
  local file="$2"

  if docker config inspect "$name" >/dev/null 2>&1; then
    if docker config rm "$name" 2>/dev/null; then
      sleep 2
    else
      echo "  config $name is in use — keeping existing"
      return 0
    fi
  fi

  docker config create "$name" "$file"
  echo "  created config: $name"
}

render_redis_session_ini() {
  local template="$ROOT_DIR/config/redis-session.ini.template"
  local output="$ROOT_DIR/config/.redis-session.ini.rendered"
  local password="${REDIS_PASSWORD:?REDIS_PASSWORD is required to render redis-session.ini}"

  if [[ ! -f "$template" ]]; then
    echo "Error: missing template $template" >&2
    exit 1
  fi

  sed "s/__REDIS_PASSWORD__/$(printf '%s' "$password" | sed 's/[&/\]/\\&/g')/g" \
    "$template" > "$output"
  echo "$output"
}

ldap_stack_enabled() {
  [[ "${STACK_FILE}" == *ldap* ]] || [[ "${ENABLE_LDAP:-false}" == "true" ]]
}
