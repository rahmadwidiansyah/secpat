# Monitoring

Target minimum untuk SecPat. Semua probe memakai endpoint publik yang sudah ada, tanpa credential.

## Endpoint

| Probe | URL | Arti | Aksi saat gagal |
|---|---|---|---|
| Liveness | `/up` | Proses PHP/nginx merespons | Restart container `api`/`web` |
| Readiness | `/api/v1/health` | Database, storage privat, dan cache dapat dipakai; 503 bila ada yang gagal | Cek detail `checks` di body, lalu DB/disk/cache |
| Dashboard | `/` | SPA supervisor tersaji | Restart container `dashboard` |
| Worker | `php artisan queue:monitor default:100` | Job tertahan di queue | Cek log worker, restart `worker` |

## Probe otomatis

```bash
API_BASE=http://127.0.0.1:8000 DASHBOARD_BASE=http://127.0.0.1:5173 ./probes.sh
```

Pasang lewat cron atau systemd timer setiap menit; kirim alert saat exit code bukan 0.

```cron
* * * * * cd /srv/secpat && API_BASE=http://127.0.0.1:8000 DASHBOARD_BASE=http://127.0.0.1:5173 ./infra/monitoring/probes.sh >> /var/log/secpat-probe.log 2>&1 || /usr/local/bin/secpat-alert "probe gagal"
```

## Uptime Kuma

`docker compose -f infra/docker/compose.production.yaml up -d uptime-kuma` menyediakan UI di port `3001`. Tambahkan monitor HTTP(s):

- `http://web/up` (interval 60 detik, retry 2)
- `http://web/api/v1/health` (interval 60 detik, keyword `"status":"ok"`)
- `http://dashboard/` (interval 60 detik)

## Log dan kapasitas

- Container memakai driver `json-file` dengan `max-size=10m`, `max-file=3`.
- Laravel produksi memakai `LOG_CHANNEL=daily` dan `LOG_DAILY_DAYS=14`.
- Disk alert: kirim peringatan saat pemakaian > 80%.

## Alert yang disarankan

- Endpoint readiness gagal 2 kali berturut-turut.
- Worker tidak memproses queue selama 10 menit saat ada job.
- Disk atau volume media > 80%.
- Backup harian tidak menghasilkan file (lihat `infra/backup` bila sudah ada).
