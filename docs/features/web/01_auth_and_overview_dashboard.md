# Web 01 — Auth & Overview Monitoring Dashboard

**Platform:** Web Supervisor Dashboard (`apps/dashboard/` — Vue 3 SPA + TypeScript + Vite + Pinia + TanStack Query)  
**Feature Modules:** `src/features/authentication/`, `src/features/overview/`, `src/api/csrf.ts`  
**Dokumen Acuan:** [DATABASE_AND_PROJECT_STRUCTURE.md](../../database/DATABASE_AND_PROJECT_STRUCTURE.md) | [PROJECT_PLAN.md](../../prd/PROJECT_PLAN.md)

---

## 1. Ringkasan & Tujuan
Menyediakan pintu masuk aman bagi supervisor pusat menggunakan **Sanctum SPA Cookie/Session + CSRF** serta halaman ringkasan operasional harian (*overview*) dengan pembaruan berkala (*polling*).

---

## 2. Alur Pengguna & Arsitektur UI
1. **Login SPA (`features/authentication`)**
   - Mengambil CSRF cookie (`GET /sanctum/csrf-cookie`), lalu mengirim kredensial ke `POST /api/v1/auth/login` melalui Axios (`withCredentials: true`).
   - Memverifikasi bahwa `role === 'supervisor'`; token tidak pernah disimpan di `localStorage`.
   - `route_guards.ts` menjaga seluruh rute privat dan mengarahkan ke halaman login jika session berakhir (`401`).
2. **Halaman Overview Harian (`features/overview`)**
   - Menggunakan **TanStack Query** dengan interval *polling* berkala (tanpa WebSocket di MVP) untuk menampilkan:
     - Daftar satpam yang sedang **On-Duty** (`duty_sessions` aktif, termasuk petugas yang sedang istirahat di dalam shift).
     - Progres putaran patroli hari ini (selesai, sedang berjalan, terlambat, atau *checkpoint* belum dikunjungi).
     - Banner/antrean prioritas untuk laporan **URGENT** aktif dan jumlah satpam yang sudah/belum melakukan *acknowledgement*.
     - Peringatan perangkat atau sinkronisasi (*sync warning* / *manual review* verifikasi wajah).

---

## 3. Aturan State Management
- **TanStack Query:** Mengelola seluruh *server state*, caching, pagination, invalidation, dan *polling* berkala.
- **Pinia:** Hanya untuk *UI state* global (status sidebar, filter tanggal aktif, preferensi tampilan). Dilarang menyalin mentah cache API ke Pinia.

---

## 4. Acceptance Criteria
- [ ] Login dan logout menggunakan Sanctum SPA cookie + CSRF tanpa menyimpan token di `localStorage`.
- [ ] Akun dengan role `guard` ditolak masuk ke Web Supervisor Dashboard.
- [ ] Halaman *overview* melakukan *polling* otomatis untuk memperbarui status *duty*, progres patroli, dan antrean *urgent*.
