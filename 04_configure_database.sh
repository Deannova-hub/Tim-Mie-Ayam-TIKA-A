#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

${SUDO:-} systemctl enable --now mariadb 2>/dev/null || ${SUDO:-} systemctl enable --now mysql 2>/dev/null

${SUDO:-} tee /etc/my.cnf.d/server.cnf >/dev/null <<'EOF'
[mysqld]
bind-address = 127.0.0.1
skip-name-resolve = 1
EOF
${SUDO:-} systemctl restart mariadb 2>/dev/null || ${SUDO:-} systemctl restart mysql

escaped_pass=${DB_PASS//\'/\'\'}
${SUDO:-} mariadb -uroot <<SQL
CREATE DATABASE IF NOT EXISTS \`${DB_NAME}\`;
CREATE USER IF NOT EXISTS '${DB_USER}'@'127.0.0.1' IDENTIFIED BY '${escaped_pass}';
ALTER USER '${DB_USER}'@'127.0.0.1' IDENTIFIED BY '${escaped_pass}';
GRANT ALL PRIVILEGES ON \`${DB_NAME}\`.* TO '${DB_USER}'@'127.0.0.1';
FLUSH PRIVILEGES;
SQL
