#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

status=0

for attempt in {1..20}; do
  if curl -fsS http://127.0.0.1/health >/dev/null 2>&1; then
    echo "[PASS] Nginx gateway and backend are healthy"
    break
  fi
  if [[ $attempt -eq 20 ]]; then
    echo "[FAIL] Nginx/health endpoint unavailable" >&2
    status=1
  fi
  sleep 1
done

systemctl is-active --quiet webapp.service \
  && echo "[PASS] webapp.service is active" \
  || { echo "[FAIL] webapp.service is inactive" >&2; status=1; }

systemctl is-active --quiet nginx \
  && echo "[PASS] nginx is active" \
  || { echo "[FAIL] nginx is inactive" >&2; status=1; }

if ss -ltn | awk '$4 ~ /:3306$/ { found=1 } END { exit(found ? 0 : 1) }'; then
  if ss -ltn | awk '$4 ~ /127\.0\.0\.1:3306$/ { found=1 } END { exit(found ? 0 : 1) }'; then
    echo "[PASS] MariaDB listens only on loopback"
  else
    echo "[FAIL] MariaDB is not isolated to loopback" >&2
    status=1
  fi
else
  echo "[WARN] MariaDB listener was not detected"
fi

exit "$status"
