#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

case "${OS_ID:-}" in
  ubuntu|debian)
    export DEBIAN_FRONTEND=noninteractive
    ${SUDO:-} apt-get update -y
    ${SUDO:-} apt-get install -y nginx mariadb-server mariadb-client python3 python3-venv python3-pip openssl gettext logrotate ufw nmap apache2-utils
    ;;
  rhel|rocky|almalinux|fedora)
    ${SUDO:-} dnf install -y nginx mariadb-server mariadb python3 python3-pip openssl gettext logrotate policycoreutils-python-utils nmap httpd-tools
    ;;
  *)
    echo "[ERROR] OS package family not detected." >&2
    exit 1
    ;;
esac
