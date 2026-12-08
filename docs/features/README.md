# Indeks Spesifikasi Fitur per Platform

Dokumentasi detail setiap fitur dipecah per platform agar tim **Android (Flutter)**, **Backend API (Laravel 13)**, dan **Web Supervisor Dashboard (Vue 3 SPA)** memiliki panduan implementasi dan kontrak yang jelas tanpa saling bercampur.

## Keputusan Operasional Terkonfirmasi (Baseline v1.0)
1. **Struktur Dokumentasi Fitur:** Dipisah per platform (`mobile/`, `backend/`, `web/`).
2. **Batasan Mode Offline:** Mode *offline* digunakan **untuk melanjutkan `duty_session` dan `patrol_session` yang sudah dimulai saat online**. Check-in shift dan memulai sesi baru memerlukan koneksi online.
3. **Aturan Foto & Random Selfie:** Foto lokasi mengikuti pengaturan masing-masing checkpoint (`requires_photo` / `photo_required`). Foto **random selfie ikut diunggah** ke server (`media_role = 'random_selfie'`) sebagai bukti audit di samping hasil verifikasi wajah lokal; *face template/embedding* tetap terenkripsi lokal di perangkat.
4. **Broadcast Laporan Urgent:** Daftar penerima (`incident_recipients`) dihitung dari satpam dengan `duty_sessions` berstatus `active` **pada saat server menerima laporan**. Satpam yang sedang beristirahat di dalam shift aktif **tetap menerima broadcast urgent**.

---

## 1. Android App (`docs/features/mobile/`)
- [01 — Auth, Device Binding & Session Guard](./mobile/01_auth_and_device_binding.md)
- [02 — Duty Shift & Schedule](./mobile/02_duty_shift_and_schedule.md)
- [03 — Patrol Execution, QR & Route Validation](./mobile/03_patrol_execution_and_qr.md)
- [04 — Evidence Capture & Local Face Verification](./mobile/04_evidence_and_face_verification.md)
- [05 — Incident Reporting & Urgent Inbox](./mobile/05_incident_and_urgent_inbox.md)
- [06 — Offline Sync Engine & Outbox](./mobile/06_offline_sync_and_outbox.md)

## 2. Backend API (`docs/features/backend/`)
- [01 — Auth, Device Binding & RBAC](./backend/01_auth_device_and_rbac.md)
- [02 — Location Master, QR Signing & Routing](./backend/02_location_qr_and_routing.md)
- [03 — Scheduling, Duty & Patrol Sessions](./backend/03_scheduling_duty_and_patrol.md)
- [04 — Sync Ingestion & Media Pipeline](./backend/04_sync_ingestion_and_media.md)
- [05 — Incident Broadcast, Workflow & PDF Generation](./backend/05_incident_broadcast_and_pdf.md)
- [06 — Audit Log, Integrity & UU PDP Compliance](./backend/06_audit_and_compliance.md)

## 3. Web Supervisor Dashboard (`docs/features/web/`)
- [01 — Auth & Overview Monitoring Dashboard](./web/01_auth_and_overview_dashboard.md)
- [02 — Guard & Device Management](./web/02_guard_and_device_management.md)
- [03 — Location, QR, Route & Schedule Management](./web/03_location_qr_route_and_schedule.md)
- [04 — Duty & Patrol Monitoring](./web/04_duty_and_patrol_monitoring.md)
- [05 — Incident Triage, Follow-Up & PDF Versioning](./web/05_incident_tindak_lanjut_and_pdf.md)
- [06 — Operational Reports & Audit Logs](./web/06_reports_and_audit_logs.md)
