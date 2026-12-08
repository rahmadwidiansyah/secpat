# Backend API & Worker (`apps/server`)

**Stack:** Laravel 13 (Modular Monolith) + PostgreSQL + Laravel Sanctum + Database Queue + Private S3 Object Storage.

## Batas Tanggung Jawab
- Validasi bisnis final, autentikasi/otorisasi (Sanctum PAT mobile & SPA cookie/CSRF dashboard).
- Manajemen master data lokasi, jadwal, rute, penugasan, insiden, dan penomoran dokumen (`document_sequences`).
- Sinkronisasi *idempotent* (`/api/v1/sync/push` & `/api/v1/sync/pull` via `sync_changes`).
- Pembuatan PDF insiden & pengiriman notifikasi FCM via Queue Worker.
