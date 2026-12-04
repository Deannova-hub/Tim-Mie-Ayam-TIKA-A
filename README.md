# UK5 Infrastructure Portfolio

Portofolio ini menyediakan aplikasi Flask, deployment Bash idempoten, MariaDB loopback,
Nginx reverse proxy, systemd sandboxing, health check, serta artefak peer-audit.

## Struktur

- `deploy.sh`: orchestrator deployment satu baris perintah.
- `scripts/`: provisioning, package, database, hardening, dan konfigurasi aplikasi.
- `systemd/`: unit service backend.
- `configs/`: template Nginx dan logrotate.
- `tests/`: health, chaos, dan peer-audit scripts.
- `RUNBOOK.md`: dokumentasi operasional enam bab.

## Quick Start

```bash
cp env.example .env
chmod 0600 .env
sudo ./deploy.sh
sudo ./tests/health_check.sh
```

Gunakan `.env.example` hanya sebagai template dan jangan menyimpan credential nyata di Git.

## Test dan Evidence

```bash
sudo ./tests/chaos_test.sh
./tests/peer_audit.sh <target-ip> evidence/
systemd-analyze security webapp.service --no-pager
```
