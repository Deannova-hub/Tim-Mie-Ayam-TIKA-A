# Technical Runbook UK5

## 1. Ikhtisar Arsitektur

Klien publik mengakses Nginx pada port 80. Nginx meneruskan permintaan ke Gunicorn pada
`127.0.0.1:8000`. Gunicorn menjalankan Flask sebagai user sistem `webapp`. MariaDB hanya
terikat pada `127.0.0.1:3306`.

```text
Public Client -> :80 Nginx -> :8000 Gunicorn/Flask -> :3306 MariaDB(loopback)
```

Keputusan utama:
- Service aplikasi tidak dieksekusi sebagai root.
- Systemd menggunakan `ProtectSystem=strict`, `ProtectHome=true`, `PrivateTmp=true`,
  `NoNewPrivileges=true`, dan `Restart=always`.
- Database dan socket backend tidak dipublikasikan.

## 2. Prasyarat Sistem

- Ubuntu 24.04 LTS atau Debian 12; alternatif keluarga RHEL dapat digunakan.
- AlmaLinux/Rocky/Fedora menggunakan SELinux yang tetap aktif; deployment mengatur
  label file dan izin koneksi proxy secara persisten.
- VM minimal: 2 vCPU, 2 GB RAM, 20 GB penyimpanan.
- Akses root atau sudo.
- DNS/akses internet untuk package repository.
- Port 22 dan 80 tersedia untuk SSH dan HTTP.

## 3. Prosedur Deployment

```bash
git clone <repository-url> project-root
cd project-root
cp env.example .env
nano .env
chmod 0600 .env
sudo ./deploy.sh
sudo ./tests/health_check.sh
```

Deployment bersifat idempoten dan dapat dijalankan ulang. Skrip menghasilkan nilai
`DB_PASS` acak jika `.env` belum ada. Jangan mengeksekusi deployment dan memasukkan
secret secara manual pada VM clean.

Verifikasi:

```bash
systemctl status webapp.service nginx mariadb --no-pager
curl -fsS http://127.0.0.1/health
ss -ltn | grep 3306
nginx -t
```

## 4. SOP Pemeliharaan

1. Cek service harian:
   `./tests/health_check.sh`
2. Rotasi log dijalankan harian dan mempertahankan 30 versi terkompresi.
3. Cek integritas:
   `/usr/local/bin/check_integrity.sh`
4. Cek keamanan unit:
   `systemd-analyze security webapp.service --no-pager`
5. Backup MariaDB:
   `mariadb-dump --single-transaction --routines webapp_db | gzip > /var/backups/webapp-$(date +%F).sql.gz`
6. Patch OS:
   - Debian/Ubuntu: `sudo apt update && sudo apt upgrade -y`
   - AlmaLinux/Rocky/Fedora: `sudo dnf upgrade -y`

## 5. Playbook Troubleshooting

### Service aktif tetapi aplikasi tidak merespons
```bash
systemctl status webapp.service --no-pager
journalctl -xeu webapp.service -n 100 --no-pager
ss -ltnp | grep 8000
curl -v http://127.0.0.1:8000/health
```

### Nginx 502
1. Pastikan `webapp.service` aktif.
2. Veriksa port `127.0.0.1:8000`.
3. Jalankan `nginx -t`.
4. Restart service via `systemctl restart webapp.service nginx`.
5. Pada keluarga RHEL, pastikan SELinux tetap aktif dan boolean proxy tersedia:
   `getsebool httpd_can_network_connect`

### Database tidak tersedia
```bash
systemctl status mariadb --no-pager
journalctl -xeu mariadb -n 100 --no-pager
mysqladmin ping
```

### Restore database
```bash
sudo systemctl stop nginx
gunzip -c /var/backups/webapp-latest.sql.gz > /tmp/restore.sql
sudo mariadb webapp_db < /tmp/restore.sql
rm -f /tmp/restore.sql
./tests/health_check.sh
sudo systemctl start nginx
```

## 6. Lampiran dan Audit Trail

Catatan pengujian wajib disimpan di folder `evidence/`:
- Output `nmap -p- -sV -T4`.
- Output `ab -n 5000 -c 100`.
- Screenshot dan waktu clean-VM deployment.
- Output `systemd-analyze security webapp.service`.
- Log chaos recovery dan `journalctl`.
- Laporan peer-audit.

Target validasi:
- Deployment selesai kurang dari lima menit dan exit code 0.
- Nmap hanya membuka layanan publik 22 dan 80/443 yang dipilih.
- Port 3306 dan 8000 tidak muncul pada interface publik.
- ApacheBench: 0 failed requests, RPS > 500, mean time/request < 50 ms.
- Recovery service: kurang dari 2 detik pada live demo; batas milestone 10 detik.
