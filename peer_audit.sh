#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

TARGET="${1:?Usage: $0 <target-ip>}"
OUTDIR="${2:-peer-audit-$(date +%Y%m%d-%H%M%S)}"
mkdir -p "$OUTDIR"

nmap -p- -sV -T4 "$TARGET" | tee "$OUTDIR/nmap.txt"
ab -n 5000 -c 100 "http://${TARGET}/" | tee "$OUTDIR/apachebench.txt"
