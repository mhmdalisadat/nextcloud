#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

load_env
require_swarm_manager

CONFIG_DIR="$ROOT_DIR/config"
CERTS_DIR="$ROOT_DIR/certs"

if [[ -z "${REDIS_PASSWORD:-}" ]] && docker secret inspect "$REDIS_PASSWORD_SECRET" >/dev/null 2>&1; then
  echo "Error: REDIS_PASSWORD must be set in .env (must match existing Swarm secret)." >&2
  exit 1
fi

if [[ -z "${REDIS_PASSWORD:-}" ]]; then
  REDIS_PASSWORD="$(generate_password)"
  echo ""
  echo "Generated REDIS_PASSWORD (save in .env — shown only once):"
  echo "$REDIS_PASSWORD"
  echo ""
fi

echo "==> Ensuring Swarm secrets"
ensure_secret "$POSTGRES_PASSWORD_SECRET" "${POSTGRES_PASSWORD:-}" "POSTGRES_PASSWORD"
ensure_secret "$REDIS_PASSWORD_SECRET" "$REDIS_PASSWORD" "REDIS_PASSWORD"
ensure_secret "$NEXTCLOUD_ADMIN_PASSWORD_SECRET" "${NEXTCLOUD_ADMIN_PASSWORD:-}" "NEXTCLOUD_ADMIN_PASSWORD"

echo "==> Rendering redis-session.ini"
SESSION_RENDERED="$(render_redis_session_ini)"
recreate_config "$REDIS_SESSION_CONFIG" "$SESSION_RENDERED"
rm -f "$SESSION_RENDERED"

if ldap_stack_enabled; then
  echo "==> LDAP stack enabled — creating LDAP configs"
  LDAP_CONF_FILE="$CONFIG_DIR/ldap.tls.conf"
  LDAP_PEM="$CERTS_DIR/ldap-ca.pem"
  LDAP_CER="$CERTS_DIR/ldap-ca.cer"

  if [[ ! -f "$LDAP_PEM" ]]; then
    echo "Error: missing $LDAP_PEM (see certs/README.md)" >&2
    exit 1
  fi

  recreate_config "$LDAP_CONF_CONFIG" "$LDAP_CONF_FILE"
  recreate_config "$LDAP_CA_PEM_CONFIG" "$LDAP_PEM"

  if [[ -f "$LDAP_CER" ]]; then
    recreate_config "$LDAP_CA_CER_CONFIG" "$LDAP_CER"
  else
    recreate_config "$LDAP_CA_CER_CONFIG" "$LDAP_PEM"
    echo "  note: ldap-ca.cer not found — reusing pem for cer config"
  fi
fi

echo ""
echo "Bootstrap complete."
echo "Next: ./scripts/deploy.sh"
