# Rencana Implementasi: Insiden, Satpam Duty Online, Shift → Jadwal → Penugasan

Mengacu pada `docs/superpowers/specs/2026-12-17-incident-presence-schedule-overhaul-design.md`.

## Urutan tugas

1. **Server insiden**: buka akses baca guard di `IncidentService::list` dan `authorizeView`; tambah `can_acknowledge` di `show`; tes feature guard/non-penerima.
2. **Mobile insiden**: `IncidentActionView` fallback `created_at`; `IncidentDetail.canAcknowledge` + `fromCache`; `getIncidentDetail` bedakan error jaringan vs respons server; tombol akui ikut flag; catatan cache di sheet; sync `incidentPuller` semua insiden; tes unit.
3. **Presence/Duty server**: `OverviewController` `on_duty` dari `GuardPresence` online belum kedaluwarsa; tes Overview.
4. **Mobile presence**: badge header dari presence, sinkron `GET /presence` saat mulai/resume, konfirmasi Off Duty saat tugas aktif; tes widget/unit.
5. **Dashboard presence**: `api/overview.ts`, `OverviewPage.vue`, `DutyMonitorPage.vue` hanya online; tes/typecheck.
6. **Skema server**: migrasi `shift_routes`, `assignment_routes`, `patrol_sessions.assignment_route_id`, unique parsial, backfill, hapus kolom lama; model + relasi; seeder.
7. **Service & API**: `AssignmentProgressService`, update `ShiftController`, `ScheduleController`, `AssignmentController`, mobile `ScheduleController` (`my/schedules`), `PatrolSessionService::start` per rute; `OperationsReportService`; tes feature.
8. **Dashboard shift/jadwal**: editor template rute di `ShiftAdmin`; penugasan inline + progress + tautan patroli di `ScheduleAdmin`; hapus menu Penugasan dan redirect; helper status + tes vitest.
9. **Mobile skema/sync/tasks**: drift schema + migrasi `assignment_routes`; sync `_applyAssignment`; entity `AssignmentRoute`; tasks tab multi-rute; detail tugas/progres; tes.
10. **Verifikasi**: `php artisan test` (subset relevan + penuh), dashboard `vue-tsc`, `npm run test`, `npm run build`; mobile `flutter analyze`, `flutter test`, build APK; deploy dashboard dan install APK; smoke test.
