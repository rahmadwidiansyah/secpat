# Web Supervisor Dashboard (`apps/dashboard`)

**Stack:** Vue 3 SPA + TypeScript + Vite + Vue Router + Pinia + TanStack Query + Axios.

## Batas Tanggung Jawab
- Autentikasi supervisor pusat menggunakan **Laravel Sanctum SPA cookie/session + CSRF** (tanpa token di `localStorage`).
- Pengelolaan master gedung, zona, *checkpoint*, QR code, rute *fixed/flexible*, shift, jadwal, satpam, dan perangkat.
- Monitoring *duty session*, progres patroli, foto bukti + metadata GPS, antrean insiden *urgent*, tindak lanjut, dokumen PDF, dan *audit log*.
