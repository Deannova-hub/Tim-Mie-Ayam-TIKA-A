#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

TARGET_PID="$(systemctl show --property MainPID --value webapp.service)"
[[ "$TARGET_PID" =~ ^[0-9]+$ ]] && [[ "$TARGET_PID" -gt 0 ]] || { echo "[FAIL] Invalid service PID"; exit 1; }

echo "[INFO] Killing webapp PID $TARGET_PID"
kill -9 "$TARGET_PID"

START="$(date +%s%3N)"
for _ in {1..100}; do
  if systemctl is-active --quiet webapp.service \
    && curl -fsS http://127.0.0.1/health >/dev/null 2>&1; then
    END="$(date +%s%3N)"
    MTTR=$((END - START))
    echo "[PASS] Recovery completed in ${MTTR}ms"
    [[ "$MTTR" -lt 2000 ]]
    exit
  fi
  sleep 0.02
done

echo "[FAIL] Service did not recover within 2 seconds" >&2
exit 1
