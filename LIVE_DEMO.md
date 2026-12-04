# Timeline Live Demo 15 Menit

## 00:00-03:00 — Arsitektur
- Diagram public, DMZ, dan loopback.
- Jelaskan isolasi database, dedicated user, dan systemd sandbox.

## 03:00-07:00 — Clean VM
- Gunakan VM fresh.
- Jalankan `git clone`, `cp env.example .env`, lalu `sudo ./deploy.sh`.
- Hentikan jika prompt muncul.
- Buktikan `./tests/health_check.sh`.

## 07:00-12:00 — Stress dan Chaos
- Jalankan `ab -n 5000 -c 100 http://127.0.0.1/`.
- Catat RPS dan failed requests.
- Jalankan `sudo ./tests/chaos_test.sh`.
- Tunjukkan `journalctl -u webapp.service --since "1 minute ago"`.

## 12:00-15:00 — Q&A
Siapkan jawaban untuk:
- Trade-off hardening versus debugging.
- Perbedaan `After`, `Requires`, dan `Wants`.
- Cara restore database.
- Cara menemukan bocoran credential atau port.
