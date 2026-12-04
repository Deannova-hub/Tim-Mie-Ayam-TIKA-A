#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

getent group webapp >/dev/null || ${SUDO:-} groupadd --system webapp
if ! id webapp >/dev/null 2>&1; then
  ${SUDO:-} useradd --system --gid webapp --home-dir /var/www/webapp --no-create-home --shell /sbin/nologin webapp
fi

${SUDO:-} install -d -o webapp -g webapp -m 0750 /var/www/webapp
${SUDO:-} install -d -o webapp -g webapp -m 0750 /var/www/webapp/data
${SUDO:-} install -d -o webapp -g webapp -m 0750 /var/log/webapp
