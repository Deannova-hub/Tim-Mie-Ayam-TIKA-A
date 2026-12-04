#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

error_handler() {
  local line_no="$1"
  local command="$2"
  echo "[CRITICAL ERROR] '$command' failed at line $line_no" >&2
  exit 1
}
trap 'error_handler "$LINENO" "$BASH_COMMAND"' ERR
trap 'echo "[INFO] Deployment interrupted."; exit 130' INT TERM

cd "$SCRIPT_DIR"

if [[ $EUID -ne 0 ]]; then
  command -v sudo >/dev/null 2>&1 || { echo "[ERROR] Run as root or install sudo." >&2; exit 1; }
  SUDO="sudo"
else
  SUDO=""
fi

if [[ -f /etc/os-release ]]; then
  # shellcheck disable=SC1091
  . /etc/os-release
else
  echo "[ERROR] /etc/os-release not found." >&2
  exit 1
fi

if [[ ! -f .env ]]; then
  cp env.example .env
  DB_PASS="$(openssl rand -hex 24 2>/dev/null || tr -dc 'A-Za-z0-9' </dev/urandom | head -c 32)"
  sed -i "s/^DB_PASS=.*/DB_PASS=${DB_PASS}/" .env
  chmod 0600 .env
  echo "[INFO] Generated an isolated .env file."
fi
chmod 0600 .env
set -a
# shellcheck disable=SC1091
. ./.env
set +a

: "${DOMAIN_NAME:?DOMAIN_NAME is required}"
: "${APP_HOST:?APP_HOST is required}"
: "${APP_PORT:?APP_PORT is required}"
: "${DB_NAME:?DB_NAME is required}"
: "${DB_USER:?DB_USER is required}"
: "${DB_PASS:?DB_PASS is required}"
[[ ${DB_PASS} == "change-this-placeholder" ]] && { echo "[ERROR] Replace DB_PASS in .env." >&2; exit 1; }

case "${ID:-}" in
  ubuntu|debian)
    export DEBIAN_FRONTEND=noninteractive
    ;;
  rhel|rocky|almalinux|fedora)
    ;;
  *)
    echo "[ERROR] Unsupported OS: ${PRETTY_NAME:-$ID}" >&2
    exit 1
    ;;
esac

export SCRIPT_DIR SUDO OS_ID="${ID:-}" DB_NAME DB_USER DB_PASS DB_HOST APP_HOST APP_PORT DOMAIN_NAME
bash scripts/01_setup_users.sh
bash scripts/02_install_deps.sh
bash scripts/04_configure_database.sh
bash scripts/03_configure_sec.sh
bash scripts/05_configure_app.sh

bash tests/health_check.sh
echo "[SUCCESS] Deployment completed with exit code 0."
