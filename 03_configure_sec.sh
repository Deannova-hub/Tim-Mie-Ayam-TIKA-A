#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

for svc in telnet.socket rsh.socket rexec.socket tftp.socket avahi-daemon; do
  if ${SUDO:-} systemctl is-active --quiet "$svc" 2>/dev/null; then
    ${SUDO:-} systemctl stop "$svc" || true
    ${SUDO:-} systemctl disable "$svc" || true
  fi
done

${SUDO:-} chmod 0600 /etc/shadow /etc/gshadow
${SUDO:-} chmod 0644 /etc/passwd /etc/group
if [[ -f /etc/sudoers ]]; then ${SUDO:-} chmod 0440 /etc/sudoers; fi

for user in bin daemon adm lp sync shutdown halt mail operator games ftp; do
  if id "$user" >/dev/null 2>&1; then
    ${SUDO:-} passwd -l "$user" >/dev/null 2>&1 || true
  fi
done

${SUDO:-} install -d -m 0750 /var/log
${SUDO:-} sha256sum \
  /etc/passwd /etc/shadow /etc/ssh/sshd_config \
  /etc/nginx/nginx.conf /etc/systemd/system/webapp.service \
  2>/dev/null | ${SUDO:-} tee /var/log/sys_baseline.sha256 >/dev/null || true
${SUDO:-} chmod 0600 /var/log/sys_baseline.sha256

if [[ -d /etc/ssh/sshd_config.d ]]; then
  ${SUDO:-} tee /etc/ssh/sshd_config.d/99-webapp-hardening.conf >/dev/null <<'EOF'
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
PubkeyAuthentication yes
X11Forwarding no
EOF
  ${SUDO:-} sshd -t 2>/dev/null && ${SUDO:-} systemctl restart sshd 2>/dev/null || ${SUDO:-} systemctl restart ssh 2>/dev/null || true
fi

${SUDO:-} tee /usr/local/bin/check_integrity.sh >/dev/null <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
if ! sha256sum --status -c /var/log/sys_baseline.sha256 2>/dev/null; then
  logger -p auth.alert "[SECURITY ALERT] Configuration integrity violation detected"
  exit 1
fi
EOF
${SUDO:-} chmod 0750 /usr/local/bin/check_integrity.sh
${SUDO:-} tee /etc/cron.d/sys-integrity >/dev/null <<'EOF'
SHELL=/bin/bash
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin
0 * * * * root /usr/local/bin/check_integrity.sh
EOF
${SUDO:-} chmod 0644 /etc/cron.d/sys-integrity

if command -v ufw >/dev/null 2>&1; then
  ${SUDO:-} ufw --force reset >/dev/null
  ${SUDO:-} ufw default deny incoming
  ${SUDO:-} ufw default allow outgoing
  ${SUDO:-} ufw allow 22/tcp
  ${SUDO:-} ufw allow 80/tcp
  ${SUDO:-} ufw --force enable
elif command -v firewall-cmd >/dev/null 2>&1; then
  ${SUDO:-} systemctl enable --now firewalld
  ${SUDO:-} firewall-cmd --permanent --zone=public --set-target=DROP
  ${SUDO:-} firewall-cmd --permanent --zone=public --add-service=ssh
  ${SUDO:-} firewall-cmd --permanent --zone=public --add-service=http
  ${SUDO:-} firewall-cmd --reload
fi
