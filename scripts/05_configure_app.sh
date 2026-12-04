#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

PROJECT_DIR="${SCRIPT_DIR}"
${SUDO:-} install -d -o webapp -g webapp -m 0750 /var/www/webapp
${SUDO:-} install -o webapp -g webapp -m 0640 app.py requirements.txt /var/www/webapp/

${SUDO:-} python3 -m venv /var/www/webapp/.venv
${SUDO:-} /var/www/webapp/.venv/bin/pip install --disable-pip-version-check -q -r /var/www/webapp/requirements.txt
${SUDO:-} install -o root -g webapp -m 0640 .env /var/www/webapp/.env

if command -v getenforce >/dev/null 2>&1 && [[ "$(getenforce)" != "Disabled" ]]; then
  if ! command -v semanage >/dev/null 2>&1; then
    echo "[ERROR] semanage is required to configure SELinux file contexts." >&2
    exit 1
  fi

  ensure_fcontext() {
    local pattern="$1"
    local context="$2"
    if ${SUDO:-} semanage fcontext -l -C | grep -Fq -- "$pattern"; then
      ${SUDO:-} semanage fcontext -m -t "$context" "$pattern"
    else
      ${SUDO:-} semanage fcontext -a -t "$context" "$pattern"
    fi
  }

  ensure_fcontext '/var/www/webapp/\.env' etc_t
  ensure_fcontext '/var/www/webapp/\.venv/bin/gunicorn' bin_t
  ${SUDO:-} restorecon -v /var/www/webapp/.env /var/www/webapp/.venv/bin/gunicorn
  ${SUDO:-} setsebool -P httpd_can_network_connect 1
fi

${SUDO:-} install -o root -g root -m 0644 systemd/webapp.service /etc/systemd/system/webapp.service
${SUDO:-} envsubst '${APP_PORT} ${DOMAIN_NAME}' < configs/nginx.conf.template | ${SUDO:-} tee /etc/nginx/conf.d/webapp.conf >/dev/null
${SUDO:-} nginx -t

${SUDO:-} install -o root -g root -m 0644 configs/logrotate.conf /etc/logrotate.d/webapp-stack
${SUDO:-} systemctl daemon-reload
${SUDO:-} systemctl enable --now webapp.service
${SUDO:-} systemctl enable --now nginx
${SUDO:-} systemctl restart nginx

${SUDO:-} sha256sum \
  /etc/passwd /etc/shadow /etc/ssh/sshd_config \
  /etc/nginx/nginx.conf /etc/nginx/conf.d/webapp.conf \
  /etc/systemd/system/webapp.service /etc/my.cnf.d/server.cnf \
  2>/dev/null | ${SUDO:-} tee /var/log/sys_baseline.sha256 >/dev/null || true
${SUDO:-} chmod 0600 /var/log/sys_baseline.sha256
