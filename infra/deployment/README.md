# Deployment

Image produksi untuk SecPat. Semua build memakai konteks repository root.

## Prasyarat

- Docker >= 29 dengan BuildKit.
- `apps/server/.env` dibuat dari `apps/server/.env.production.example`.
- Database memakai image `postgis/postgis:16-3.4-alpine`; migration `2026_12_12_000002_enable_postgis_extension` mengaktifkan ekstensi `postgis`.
- `APP_KEY` valid dan `APP_DEBUG=false`; jalankan `php artisan security:doctor` dari dalam container sebelum go-live.

## Build

```bash
# API + worker (PHP-FPM)
docker build -f infra/deployment/server/Dockerfile --target runtime -t secpat-api:local .

# Web API (nginx + public Laravel)
docker build -f infra/deployment/server/Dockerfile --target web -t secpat-web:local .

# Dashboard supervisor (static SPA)
docker build -f infra/deployment/dashboard/Dockerfile \
  --build-arg VITE_API_BASE_URL=http://localhost:8000/api/v1 \
  -t secpat-dashboard:local .
```

`VITE_API_BASE_URL` ditanam saat build dashboard; rebuild bila URL API berubah.

## Run (production-like)

```bash
docker compose -f infra/docker/compose.production.yaml up -d --build

# Migrasi manual, tidak otomatis saat container start
docker compose -f infra/docker/compose.production.yaml run --rm api php artisan migrate --force
```

- API: `http://localhost:8000` (php-fpm di balik nginx `web`)
- Dashboard: `http://localhost:5173`
- Worker: service `worker`, menjalankan `php artisan queue:work`.

## Catatan desain image

- Multi-stage: dependency Composer/Node dibuang dari image akhir.
- Base Alpine, hanya ekstensi yang dipakai: `pdo_pgsql`, `opcache`, `pcntl`.
- Build dependency `apk` dihapus dari layer akhir.
- Aplikasi berjalan sebagai `www-data`; `storage` dan `bootstrap/cache` dimiliki user tersebut.
- OPcache dengan `validate_timestamps=0`; restart container setelah deploy kode baru.
- `.env` tidak pernah dibawa ke image; konfigurasi diberikan saat runtime.
- Media privat memakai volume `media_data`, bukan disimpan di image.

## Akses publik lewat tunnel

Dashboard dipublikasikan same-origin: `/api/` dan `/sanctum/` di-proxy oleh nginx dashboard ke service `web`, sehingga cookie sesi/XSRF tetap valid di domain tunnel. Build dashboard memakai `VITE_API_BASE_URL=/api/v1`.

Tunnel Cloudflare di mesin dev diarahkan ke `http://127.0.0.1:5175`, sedangkan `cloudflared` berjalan di container jaringan terpisah. Agar origin `127.0.0.1:5175` di dalam namespace `cloudflared` bisa dijangkau, jalankan forwarder TCP:

```bash
gw=$(docker network inspect cloudflared_default --format '{{range .IPAM.Config}}{{.Gateway}}{{end}}')
docker run -d --name secpat-tunnel-forwarder --restart unless-stopped \
  --network container:cloudflare-tunnel \
  alpine/socat tcp-listen:5175,fork,reuseaddr,bind=127.0.0.1 \
  tcp-connect:$gw:5175
```

Catatan: forwarder ini menempel pada network namespace container `cloudflare-tunnel`. Jika container tunnel di-recreate, hapus dan jalankan ulang forwarder. Untuk produksi, arahkan ingress tunnel langsung ke service dashboard di jaringan Docker yang sama (`http://dashboard:80`).

