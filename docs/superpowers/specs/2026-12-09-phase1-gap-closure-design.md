# Phase 1 Gap Closure — Design

Tanggal: 2026-12-09  
Status: draft untuk approval  
Lingkup: menutup gap 1–7 pada `docs/implementation/PHASE0_PHASE1_ACCEPTANCE_MATRIX.md`.

## 1. Intent & why

Phase 1 sudah punya fondasi API yang terbukti (114 test server, smoke API 60/60) dan dashboard yang bisa login serta merender semua halaman (browser E2E 23/23). Acceptance web belum tuntas karena tujuh area masih PARTIAL/OPEN. Tujuan pekerjaan ini adalah membuat ketujuh area tersebut benar-benar bisa dipakai supervisor dan dibuktikan dengan test otomatis, bukan sekadar tampil.

Keberhasilan berarti:

- supervisor bisa memantau kondisi operasional harian dari satu halaman overview yang memperbarui diri;
- supervisor bisa menelusuri satu sesi patroli sampai checkpoint, timeline, foto, dan hasil verifikasi wajah;
- supervisor bisa membuat rekap operasional dan mengekspornya ke CSV;
- supervisor bisa melihat siapa penerima URGENT yang sudah/belum acknowledge;
- supervisor bisa mengelola perangkat dengan alasan revoke wajib dan melihat versi aplikasi;
- supervisor bisa mengelola checkpoint/checklist, route, dan QR cetak dari UI;
- supervisor bisa membuat, mengedit, dan menonaktifkan satpam dari UI.

## 2. Goals

1. Gap 1 — overview + polling otomatis.
2. Gap 2 — detail patroli: checkpoint, checklist, timeline device-vs-server, bukti foto, verifikasi wajah.
3. Gap 3 — laporan operasional + ekspor CSV.
4. Gap 4 — daftar penerima URGENT + status acknowledge.
5. Gap 5 — `app_version` perangkat + revoke dengan alasan wajib.
6. Gap 6 — UI checkpoint/checklist, route builder, QR PNG/PDF.
7. Gap 7 — UI create/edit/deactivate satpam.

## 3. Non-goals

- Tidak menyentuh Phase 0 atau pengujian hardware Android.
- Tidak menambah fitur di luar tujuh gap di atas.
- Tidak mengubah database kerja `security_patrol`; semua E2E memakai `security_patrol_e2e`.
- Tidak melakukan refactor besar pada 15 halaman admin yang sudah ada.
- Tidak menambah WebSocket; overview tetap polling.
- Tidak menyimpan token di `localStorage`.
- Tidak menampilkan embedding, template, landmark, atau similarity score mentah.

Di luar lingkup (tetap gap 8–10): detail diff audit, defense-in-depth `session-login` untuk role guard, dan `resolution_photo`.

## 4. Anti-goals

- UI yang menampilkan angka/daftar palsu saat API belum menyediakan data.
- Mencentang acceptance hanya karena halaman ada.
- Memakai `setInterval` liar tanpa cleanup atau query cache yang konsisten.
- Mengekspor CSV dari data yang belum difilter sama dengan tampilan.
- Membuat endpoint baru yang tidak dipakai UI atau sebaliknya.

## 5. Constraints

- Stack tetap: Laravel 12 + PostgreSQL, Vue 3 + TypeScript + Vite + Pinia + TanStack Query.
- `VueQueryPlugin` sudah terpasang di `apps/dashboard/src/main.ts`; tinggal dipakai.
- `dompdf/dompdf` sudah ada untuk PDF insiden, tetapi **tidak ada ekstensi GD/Imagick** di lingkungan ini. Karena itu QR PNG/PDF dibuat di klien, bukan server.
- Semua route admin berada di bawah middleware `role:supervisor`; route mobile guard/supervisor yang sudah ada tidak diubah kecuali diperlukan.
- Media supervisor boleh diunduh lewat `GET /api/v1/evidences/{media}/download` yang sudah ada.
- Dashboard memakai cookie session + CSRF; `Axios` sudah mengirim `withCredentials` dan `X-XSRF-TOKEN`.

## 6. Approaches yang dipertimbangkan

### A. Irisan vertikal per gap, backend dulu — dipilih

Tiap gap diselesaikan sebagai satu irisan: endpoint + feature test, lalu UI + unit test, lalu masuk browser E2E. Irisan diurutkan dari yang paling independen ke yang paling bergantung pada data.

- Kelebihan: tiap langkah punya bukti; UI tidak pernah mendahului kontrak; kegagalan lokal mudah dilacak.
- Kekurangan: lebih banyak siklus test.

### B. Backend borongan lalu frontend borongan — tidak dipilih

Semua endpoint selesai lebih dulu, baru semua UI.

- Kelebihan: kontrak konsisten.
- Kekurangan: lama tanpa hasil yang bisa dilihat; bug UX baru ketahuan di akhir.

### C. UI dulu dengan mock — tidak dipilih

Layar dibangun dengan respons mock, backend menyusul.

- Kelebihan: progres visual cepat.
- Kekurangan: rawan kontrak melenceng dan melanggar prinsip bukti.

## 7. Urutan irisan

1. **Gap 5 + 7** — device revoke/app_version dan guard CRUD. Paling independen.
2. **Gap 6** — checkpoint/checklist, route builder, QR PNG/PDF.
3. **Gap 4** — penerima URGENT di detail insiden.
4. **Gap 2** — pengayaan endpoint patroli + halaman detail.
5. **Gap 1** — endpoint overview + halaman polling.
6. **Gap 3** — endpoint laporan + halaman + CSV.
7. **Penutup** — perluas smoke API dan browser E2E, perbarui matriks acceptance.

## 8. Perubahan backend

### 8.1 Ringkasan route

| Method | Path | Perubahan |
|---|---|---|
| GET | `/api/v1/admin/overview` | baru |
| GET | `/api/v1/admin/patrol-sessions` | perkaya endpoint yang sudah ada: filter + nama guard/route |
| GET | `/api/v1/admin/patrol-sessions/{patrolSession}` | baru, detail lengkap |
| GET | `/api/v1/incidents/{incident}` | perkaya eager load; route sudah ada dan supervisor sudah diizinkan |
| GET | `/api/v1/admin/reports/operations` | baru, JSON/CSV |
| DELETE | `/api/v1/admin/devices/{device}` | `reason` wajib |

Tidak ada route QR gambar baru; QR dirender di klien dari payload bertanda tangan yang sudah dikembalikan `POST /admin/checkpoints/{checkpoint}/qr-codes`. Tidak ada migrasi database baru.

### 8.2 Relasi model yang ditambah

- `PatrolSessionCheckpoint::checklistResults()` — `hasMany(PatrolChecklistResult::class, 'session_checkpoint_id')`.
- `PatrolEvent::media()` — `hasMany(PatrolEventMedia::class)`.
- `PatrolEvent::faceVerification()` — `hasOne(FaceVerification::class, 'patrol_event_id')`.
- `PatrolSession::faceVerifications()` — `hasMany(FaceVerification::class)`.
- `IncidentAttachment::mediaAsset()` — `belongsTo(MediaAsset::class)` (belum ada).
- `IncidentActionMedia::mediaAsset()` — `belongsTo(MediaAsset::class)` (belum ada; model ini saat ini tanpa relasi).
- `IncidentAction::media()` sudah ada dan memakai `IncidentActionMedia`.
- `PatrolSession::assignment()` tidak diperlukan; filter building memakai snapshot `patrol_session_checkpoints.building_name_snapshot`, filter route memakai `route_id` yang sudah ada.

### 8.3 `GET /admin/overview`

Kontroler: `Api/V1/Admin/OverviewController@index`.

Response:

```json
{
  "data": {
    "generated_at": "2026-12-09T08:00:00Z",
    "on_duty": [
      {
        "id": "duty-uuid",
        "guard_user_id": "user-uuid",
        "guard_name": "Nama Satpam",
        "status": "active",
        "check_in_server_at": "2026-12-09T07:00:00Z",
        "assignment_id": "assignment-uuid",
        "route_id": "route-uuid"
      }
    ],
    "patrol_today": {
      "total": 4,
      "in_progress": 1,
      "completed": 2,
      "incomplete": 0,
      "review_required": 1,
      "sessions": [
        {
          "id": "session-uuid",
          "guard_name": "Nama Satpam",
          "route_name": "Rute A",
          "status": "completed",
          "started_at_server": "2026-12-09T07:10:00Z",
          "completed_at_server": "2026-12-09T07:40:00Z"
        }
      ]
    },
    "urgent": {
      "active_count": 2,
      "unacknowledged_count": 1,
      "incidents": [
        {
          "id": "incident-uuid",
          "report_number": "INS/2026/12/001",
          "title": "Pintu darurat terbuka",
          "priority": "urgent",
          "received_at_server": "2026-12-09T07:20:00Z",
          "recipients_total": 3,
          "recipients_acknowledged": 2
        }
      ]
    },
    "review_queue_count": 1,
    "device_alerts": {
      "pending": 0,
      "revoked": 1,
      "stale": 0
    }
  }
}
```

Aturan:

- `on_duty`: `duty_sessions.status = active`, urut `check_in_server_at` desc, maksimum 20.
- `patrol_today`: sesi dengan `started_at_server >= startOfDay(now())`; hitung status. `sessions` maksimum 10 terbaru.
- `urgent`: insiden dengan prioritas `broadcast_to_on_duty = true` dan status di `submitted`, `verified`, `in_progress`; hitung recipient total/ack.
- `review_queue_count`: `face_verifications.review_status = pending`.
- `patrol_today.review_required`: jumlah `face_verifications` pending yang terhubung ke sesi patroli yang mulai hari ini.
- `device_alerts.pending`: devices status `pending`; `revoked`: status `revoked`; `stale`: status `active` dan `last_seen_at < now()-24h`.
- Semua query dijalankan dalam satu request; tidak ada N+1 (eager load recipients dan relasi nama).

### 8.4 `GET /admin/patrol-sessions`

Query parameter:

- `from`, `to` (date, opsional) memfilter `started_at_server`.
- `status` (opsional) salah satu status patroli.
- `guard_user_id`, `route_id` (uuid, opsional).
- `per_page` (1–100, default 50).

Response tetap `{ "data": [...] }`, tiap baris memuat field lama plus:

```json
{
  "guard": {"id": "...", "name": "...", "username": "..."},
  "route": {"id": "...", "code": "...", "name": "..."}
}
```

### 8.5 `GET /admin/patrol-sessions/{patrolSession}`

Kontroler: `Admin/PatrolSessionController@show`. Response:

```json
{
  "data": {
    "id": "...",
    "status": "completed",
    "guard_user_id": "...",
    "guard": {"id": "...", "name": "...", "username": "..."},
    "route": {"id": "...", "code": "...", "name": "...", "version": 3},
    "started_at_device": "...",
    "started_at_server": "...",
    "completed_at_device": "...",
    "completed_at_server": "...",
    "sequence_mode_snapshot": "fixed",
    "completion_summary": {"total_checkpoints": 3, "visited": 2, "skipped": 1},
    "checkpoints": [
      {
        "id": "session-checkpoint-uuid",
        "checkpoint_id": "checkpoint-uuid",
        "code": "CP-1",
        "name": "Pintu Utama",
        "zone_name": "Lantai 1",
        "building_name": "Gedung A",
        "planned_order": 1,
        "is_required": true,
        "photo_required": true,
        "minimum_dwell_seconds": 30,
        "status": "visited",
        "visited_at_device": "...",
        "visit_count": 1,
        "checklist_results": [
          {
            "item_key": "door_locked",
            "label": "Pintu terkunci",
            "result": "pass",
            "note": null,
            "checked_at_device": "..."
          }
        ]
      }
    ],
    "events": [
      {
        "id": "event-uuid",
        "event_type": "checkpoint.scanned",
        "validation_status": "valid",
        "validation_reason": null,
        "local_sequence": 1,
        "occurred_at_device": "...",
        "received_at_server": "...",
        "latitude": -6.2,
        "longitude": 106.8,
        "gps_accuracy_m": 8.5,
        "payload": {"data": {"reason": null}},
        "media": [
          {
            "id": "media-uuid",
            "media_role": "checkpoint_photo",
            "mime_type": "image/jpeg",
            "sha256": "...",
            "captured_at_device": "...",
            "latitude": -6.2,
            "longitude": 106.8,
            "gps_accuracy_m": 8.5,
            "download_path": "/api/v1/evidences/media-uuid/download"
          }
        ],
        "face_verification": {
          "result": "failed",
          "liveness_result": "passed",
          "model_version": "e2e-1",
          "review_status": "pending",
          "review_note": null,
          "performed_at_device": "..."
        }
      }
    ],
    "face_verifications": [
      {
        "id": "face-uuid",
        "result": "failed",
        "liveness_result": "passed",
        "model_version": "e2e-1",
        "review_status": "pending",
        "review_note": null,
        "performed_at_device": "...",
        "patrol_event_id": "event-uuid"
      }
    ]
  }
}
```

Aturan:

- `code`, `name`, `zone_name`, `building_name` diambil dari kolom snapshot `patrol_session_checkpoints`, sehingga tetap benar walau checkpoint berubah setelah sesi selesai.
- Event diurutkan `occurred_at_device` lalu `received_at_server`.
- Checklist result ikut dimuat per checkpoint (memakai `item_key_snapshot`/`label_snapshot`).
- Media hanya metadata + path unduh; tidak ada isi biner di JSON.
- `similarity_score` tidak dikirim.
- Guard tidak boleh mengakses route admin ini (middleware `role:supervisor`).

### 8.6 `GET /incidents/{incident}` (perkaya, bukan route baru)

`IncidentService::show` sudah memuat `recipients`, `attachments`, `actions`, dan `assignments`, dan `authorizeView` sudah mengizinkan supervisor. Yang ditambahkan hanya eager load agar dashboard tidak menembak N+1:

```php
return $incident->load([
    'category', 'priority', 'reporter:id,name,username',
    'recipients.user:id,name,username',
    'attachments.mediaAsset',
    'actions.actor:id,name,username',
    'actions.media.mediaAsset',
    'assignments',
]);
```

Bentuk tambahan pada response (field insiden yang sudah ada tetap):

```json
{
  "recipients": [
    {
      "id": "recipient-uuid",
      "user": {"id": "...", "name": "...", "username": "..."},
      "notification_status": "sent",
      "queued_at": "...",
      "sent_at": "...",
      "acknowledged_at": "...",
      "acknowledgement_note": null
    }
  ],
  "attachments": [
    {
      "id": "attachment-uuid",
      "attachment_type": "incident_photo",
      "caption": null,
      "media": {
        "id": "media-uuid",
        "mime_type": "image/jpeg",
        "sha256": "...",
        "captured_at_device": "...",
        "download_path": "/api/v1/evidences/media-uuid/download"
      }
    }
  ],
  "actions": [
    {
      "id": "action-uuid",
      "action_type": "priority_changed",
      "note": "...",
      "actor": {"name": "..."},
      "metadata": {},
      "created_at": "...",
      "media": []
    }
  ],
  "assignments": []
}
```

- Perubahan bersifat aditif; aplikasi mobile tetap membaca field lama.
- `download_path` dibangun di response, bukan disimpan.
- Insiden non-urgent boleh punya `recipients` kosong; UI menampilkan empty state.
- Test baru memastikan supervisor mendapat relasi lengkap dan guard yang bukan pelapor/penerima tetap 403.

### 8.7 `GET /admin/reports/operations`

Query:

- `from` wajib, `to` wajib, `to >= from`.
- `group_by` = `day` | `week` | `month`, default `day`.
- `building_id`, `route_id`, `guard_user_id` opsional.
- `format` = `json` | `csv`, default `json`.

Definisi metrik:

- `schedules`: jumlah `patrol_schedules` dengan `duty_date` dalam rentang dan filter.
- `assignments`: jumlah `schedule_assignments` terkait schedule dalam rentang dan filter.
- `patrol_sessions`: jumlah `patrol_sessions` dengan `started_at_server` dalam rentang.
- `completed_sessions`: sesi dengan status `completed`.
- `completion_rate`: `completed_sessions / patrol_sessions * 100`, 0 jika tidak ada sesi, satu desimal.
- `checkpoints_expected`: jumlah `patrol_session_checkpoints` pada sesi terpilih.
- `checkpoints_visited`: status `visited`.
- `checkpoints_skipped`: status `skipped`.
- `checkpoints_exception`: status `exception`.
- `checkpoint_visit_rate`: `visited / expected * 100`, 0 jika expected 0, satu desimal.
- `sequence_violations`: jumlah `patrol_events` dengan `validation_reason = 'FIXED_ROUTE_ORDER_VIOLATION'` pada sesi terpilih.
- `incidents`: jumlah insiden dengan `received_at_server` dalam rentang dan filter.
- `resolved_incidents`: status `resolved` atau `closed`.
- `avg_resolution_minutes`: rata-rata `resolved_at - received_at_server` untuk insiden yang `resolved_at` tidak null, satu desimal; 0 bila tidak ada.

Filter:

- `building_id`: sesi lewat snapshot `patrol_session_checkpoints.building_name_snapshot`; insiden lewat `incidents.building_id`. `patrol_schedules`/`schedule_assignments` tidak punya gedung, jadi metrik `schedules`/`assignments` tidak difilter gedung (dan CSV menandainya di catatan).
- `route_id`: sesi `patrol_sessions.route_id`; insiden lewat `patrolSession.route_id` (insiden tanpa sesi tidak masuk saat filter route aktif); schedule/assignment lewat `schedule_assignments.route_id`.
- `guard_user_id`: sesi `guard_user_id`; insiden `reporter_user_id`; assignment lewat `guard_user_id`.
- Filter guard/route pada schedule/assignment memakai `whereHas('assignments')`.

Response JSON:

```json
{
  "data": {
    "range": {"from": "2026-12-01", "to": "2026-12-31", "group_by": "day"},
    "summary": { "...": "semua metrik di atas" },
    "by_period": [
      {"period": "2026-12-01", "...": "metrik"}
    ],
    "by_guard": [
      {"guard_user_id": "...", "name": "...", "...": "metrik"}
    ],
    "by_route": [
      {"route_id": "...", "code": "...", "name": "...", "...": "metrik"}
    ],
    "incidents_by_category": [{"category": "Suspicious", "count": 2}],
    "incidents_by_priority": [{"priority": "urgent", "count": 1}]
  }
}
```

CSV:

- `Content-Type: text/csv; charset=UTF-8`.
- `Content-Disposition: attachment; filename="operations-YYYYMMDD-YYYYMMDD.csv"`.
- Header:
  `section,period,guard,route,schedules,assignments,patrol_sessions,completed_sessions,completion_rate,checkpoints_expected,checkpoints_visited,checkpoint_visit_rate,sequence_violations,incidents,resolved_incidents,avg_resolution_minutes`
- Baris pertama `summary`, lalu `period`, `guard`, `route`. Kolom yang tidak relevan dikosongkan.
- CSV memakai filter yang sama dengan JSON.

### 8.8 Device revoke

`DeviceController@revoke` mengubah validasi menjadi:

```php
'reason' => ['required', 'string', 'max:500'],
```

- Simpan ke `revocation_reason`.
- Tetap cabut `device_sessions` dan catat audit.
- Response 200 `{message: "Device revoked."}`.
- Test baru: tanpa reason 422; dengan reason 200 dan device `revoked`; sesi perangkat dicabut.
- Smoke API dan test lama yang memanggil revoke tanpa reason diperbarui.

### 8.9 Guard, checkpoint, route

Tidak ada perubahan kontrak besar:

- Guard store/update/destroy sudah mendukung create, edit status, dan deactivate. UI yang menyusul.
- Checkpoint store/update sudah mendukung `requires_photo`, `selfie_eligible`, `gps_required`, dan `checklist_items`.
- Route store/update sudah mendukung `checkpoints[]` dan `sequence_mode`.

Feature test yang sudah ada dipertahankan; tambah test bila ada celah (misalnya checklist ikut tersimpan saat update).

## 9. Perubahan dashboard

### 9.1 Routing dan navigasi

- `/` redirect ke `/overview` (sebelumnya `/incidents`).
- Route baru:
  - `/overview` → `OverviewPage.vue`
  - `/admin/patrol/:id` → `PatrolDetailPage.vue`
  - `/admin/reports` → `ReportsPage.vue`
- Sidebar: tambah **Overview** di atas Insiden dan **Laporan** di atas Audit.
- Login sukses mengarah ke `/overview`.
- Route guard tetap: `requiresAuth` + `permission: supervisor`.

### 9.2 Overview (`OverviewPage.vue`)

- Memakai `useQuery` dari `@tanstack/vue-query`:
  - `queryKey: ['overview']`
  - `queryFn: getOverview`
  - `refetchInterval: 30000`
  - `refetchIntervalInBackground: false`
  - `staleTime: 10000`
- Empat bagian:
  1. **On duty** — daftar satpam aktif, waktu check-in, route.
  2. **Patroli hari ini** — kartu total/in progress/completed/review + tabel sesi terbaru.
  3. **URGENT** — jumlah aktif/belum ack + daftar insiden dengan rasio ack.
  4. **Perlu perhatian** — jumlah review wajah, perangkat pending/revoked/stale.
- Header menampilkan `generated_at` dan tombol **Muat ulang**.
- Loading, empty, dan error state jelas; angka tidak pernah diisi default palsu.
- Responsif: kartu grid turun menjadi satu kolom di 390px; tabel memakai wrapper scroll.

### 9.3 Detail patroli (`PatrolDetailPage.vue`)

- Memuat `getPatrolSession(id)`.
- Header: guard, route, status, waktu mulai/selesai, sequence mode, ringkasan.
- Tabel checkpoint: urutan, kode/nama, zona/gedung, status badge, visited at, checklist result.
- Timeline event: waktu device vs server, tipe, validation status/reason, GPS, media thumbnail, hasil wajah.
- Galeri bukti: filter `checkpoint_photo` / `random_selfie`; tiap kartu menampilkan gambar, GPS, akurasi, `captured_at_device`, `sha256`, tombol unduh.
- Foto dengan `face_verification.result` `failed`/`manual_review` diberi border/`data-testid` khusus dan label "Perlu review".
- Checklist result ditampilkan `pass`/`fail`/`not_applicable` + catatan.
- Empty state bila tidak ada event/media.
- Monitor list menambah filter tanggal/status/guard/route dan baris bisa diklik.

### 9.4 Detail insiden (`IncidentDetailPage.vue`)

- Tetap memakai `getIncident` yang sudah ada; endpoint `/incidents/{id}` kini memuat relasi lengkap.
- Tambah bagian **Penerima URGENT**:
  - ringkasan `acknowledged / total`;
  - tabel nama, status notifikasi, waktu kirim, waktu acknowledge, catatan;
  - badge `Belum acknowledge` untuk `acknowledged_at = null`;
  - empty state "Tidak ada penerima broadcast" untuk insiden non-urgent.
- Lampiran: tampilkan `attachments` sebagai gambar/tautan unduh.
- Aksi: tampilkan media bila ada.
- Semua alur triage/PDF yang sudah ada dipertahankan.

### 9.5 Perangkat (`DeviceAdmin.vue`)

- Halaman kustom (bukan `AdminCrudPage`).
- Kolom: pemilik, nama perangkat, platform, `app_version`, status, `last_seen_at`, `revoked_at`, aksi.
- Filter status dan pencarian pemilik (opsional, memakai query API yang sudah ada).
- Tombol **Revoke** membuka dialog dengan textarea alasan wajib.
  - Tombol konfirmasi disabled sampai alasan tidak kosong.
  - Mengirim `DELETE /admin/devices/{id}` dengan body `{reason}`.
  - Setelah sukses, reload dan tampilkan pesan.
- Badge status: `active` (hijau), `pending` (kuning), `revoked` (merah).
- Tidak ada aksi hapus tanpa alasan.

### 9.6 Satpam (`GuardAdmin.vue`)

- Tombol **Tambah Satpam** membuka form:
  `name`, `username`, `email` (opsional), `phone` (opsional), `password`, `password_confirmation`, `employee_number`, `hired_at`, `status`.
- Edit baris membuka form tanpa password:
  `name`, `username`, `email`, `phone`, `employee_number`, `hired_at`, `status`.
- Status: `active`, `inactive`, `suspended`.
- Aksi **Nonaktifkan** memakai `PATCH` status `inactive` (bukan menghapus histori) dengan dialog konfirmasi.
- Reset password dan hapus tetap ada.
- Tabel menampilkan employee number dan status; tidak menampilkan password.

### 9.7 Checkpoint (`CheckpointAdmin.vue`)

- Halaman kustom.
- Daftar: kode, nama, zona, `requires_photo`, `selfie_eligible`, status, aksi.
- Form create/edit:
  - zona (select dari `/admin/zones`),
  - kode, nama, deskripsi lokasi,
  - latitude, longitude, radius GPS, `gps_required`,
  - `requires_photo`, `selfie_eligible`, `is_active`,
  - checklist items dinamis: `item_key`, `label`, `description`, `is_required`, `sort_order`, tombol tambah/hapus.
- Edit memanggil `GET /admin/checkpoints/{id}` agar checklist ikut termuat.
- Validasi klien: field wajib, checklist `item_key` unik.
- Error 422 dari server ditampilkan.

### 9.8 Route (`RouteAdmin.vue`)

- Halaman kustom.
- Daftar: kode, nama, mode, versi, jumlah checkpoint, status.
- Form create/edit:
  - kode, nama, deskripsi,
  - `sequence_mode` select fixed/flexible,
  - estimasi durasi, `selfie_min`, `selfie_max`, `is_active`,
  - builder checkpoint: pilih checkpoint → tambah; tabel urutan dengan tombol naik/turun, `is_required`, `photo_required` (inherit/ya/tidak), `minimum_dwell_seconds`, `notes`.
- `sequence_order` dihitung dari urutan tabel.
- Peringatan: perubahan menaikkan versi route dan hanya berlaku untuk sesi baru.
- Edit memanggil `GET /admin/routes/{id}`.

### 9.9 QR (`QrCodeAdmin.vue`)

- Tetap memakai endpoint issue/revoke yang ada.
- Setelah issue, response `qr` (string payload) dirender menjadi QR.
- Modul baru `src/lib/qr.ts`:
  - `toPngDataUrl(payload: string, size?: number): Promise<string>` memakai `qrcode`.
  - `downloadPng(payload, filename)`.
  - `downloadPdf(payload, meta)` memakai `jspdf`, satu halaman stiker berisi QR, kode/nama checkpoint, versi, dan tanggal.
- UI:
  - preview QR,
  - tombol **Unduh PNG** dan **Unduh PDF**,
  - tombol **Cetak** membuka jendela cetak sederhana (opsional, memakai print stylesheet).
- Dependensi baru: `qrcode`, `@types/qrcode`, `jspdf`.
- Payload yang dirender adalah payload bertanda tangan dari server; private key tidak pernah masuk browser.

### 9.10 Laporan (`ReportsPage.vue`)

- Filter: `from`, `to` (default awal bulan–hari ini), `group_by` (hari/minggu/bulan), gedung, rute, satpam.
- Kartu ringkasan: kepatuhan penyelesaian, kunjungan checkpoint, total insiden, rata-rata waktu penyelesaian.
- Tabel: per periode, per satpam, per rute; breakdown insiden per kategori/prioritas.
- Tombol **Ekspor CSV** memanggil endpoint yang sama dengan `format=csv` dan `responseType: 'blob'`, lalu memicu unduhan.
- Loading/empty/error; filter yang dipakai CSV sama dengan yang terlihat.

### 9.11 API client

- `src/api/admin.ts`: tambah tipe dan fungsi `getOverview`, `listPatrolSessions(params)`, `getPatrolSession`, `getOperationsReport`, `downloadOperationsCsv`, `revokeDevice`.
- `src/api/incidents.ts`: `getIncident` tetap menembak `/incidents/{id}`; tipe `Incident` ditambah `recipients`, `attachments`, `actions`, `assignments` yang lengkap.
- Semua error 401/403/422 ditangani dengan pesan yang bisa dibaca; tidak ada fallback data palsu.

## 10. Kontrak status & error

- 401: redirect `/login` (sudah ditangani router/axios).
- 403: tampilkan "Tidak punya akses" dan jangan retry.
- 422: tampilkan pesan validasi dari server; form tetap terbuka.
- 404: empty/not-found state.
- 5xx: error state dengan tombol **Coba lagi**.
- Loading memakai `LoadingState`; empty memakai `EmptyState`; error memakai `ErrorState`.

## 11. Aksesibilitas & responsif

- Semua form memakai `<label>` yang terhubung ke input.
- Dialog revoke memakai `ConfirmDialog` yang sudah punya focus trap/Escape; tambahkan slot konten untuk textarea.
- Tombol ikon (naik/turun/hapus) punya `aria-label`.
- Status badge tidak hanya warna; ada teks.
- Tabel dibungkus `.table-wrap` agar bisa scroll horizontal di layar kecil.
- Uji keyboard: Tab mencapai kontrol utama, Escape menutup dialog, fokus kembali ke pemicu.
- Uji 390px, 768px, 1440px untuk overflow.

## 12. Strategi test

### 12.1 Backend feature test

- `tests/Feature/Admin/OverviewTest.php`
  - supervisor mendapat struktur lengkap dan angka benar;
  - guard 403;
  - tidak ada data → angka 0 dan array kosong.
- `tests/Feature/Admin/PatrolSessionDetailTest.php`
  - filter list;
  - detail memuat checkpoint, checklist, event, media, face verification;
  - media tidak memuat biner;
  - guard 403.
- `tests/Feature/Admin/IncidentDetailTest.php`
  - recipients + user + ack;
  - attachments/actions;
  - guard 403.
- `tests/Feature/Admin/ReportsTest.php`
  - metrik dihitung benar untuk fixture kecil;
  - filter guard/route/building;
  - CSV header + baris;
  - rentang invalid 422.
- `tests/Feature/Admin/DeviceRevokeTest.php`
  - alasan wajib 422;
  - revoke 200, sesi perangkat dicabut, audit.
- Test checkpoint/route/guard yang ada dipertahankan; tambah assertion checklist/route builder bila belum ada.

### 12.2 Dashboard unit test

- `overview-api.spec.ts`: query mengembalikan tipe yang diharapkan (mock axios).
- `reports-api.spec.ts`: parameter filter dan CSV blob.
- `qr.spec.ts`: PNG data URL berawalan `data:image/png`; generator PDF dipanggil dengan payload/meta.
- `admin-workflows.spec.ts`: kontrak form guard/checkpoint/route dan field wajib.
- `responsive-contract.spec.ts`: halaman baru memakai wrapper tabel dan tidak memaksa lebar tetap.

### 12.3 Browser E2E

Perluas `tests/e2e/phase1-api-smoke.sh`:

- device list memuat `app_version`;
- revoke tanpa alasan 422, dengan alasan 200;
- guard CRUD: create, update status inactive, pastikan histori tidak hilang;
- checkpoint dengan checklist dan `requires_photo`;
- route fixed dan flexible dengan checkpoint;
- QR issue + revoke (payload tetap);
- fixture patroli: guard login dengan device → duty start → patrol start → scan checkpoint → checklist → upload foto + complete → face verification `manual_review`;
- fixture insiden URGENT: buat insiden urgent, guard acknowledge, pastikan recipients punya ack;
- laporan JSON + CSV 200 dan header benar.

Perluas `tests/e2e/phase1-browser.mjs`:

- login → `/overview`, cek kartu dan daftar;
- buka detail insiden, cek penerima URGENT dan status ack;
- buka monitor patroli → detail, cek checklist, timeline, foto, badge review;
- buat guard dari UI, edit status;
- buat checkpoint dengan checklist dari UI;
- buat route dengan checkpoint dari UI;
- issue QR, unduh PNG dan PDF (Playwright `download` event, cek nama file/ukuran > 0);
- buka laporan, filter, ekspor CSV (download event, cek header);
- uji keyboard, 390px overflow, dan console error (abaikan 401 probe).

### 12.4 Evidence yang diperbarui

- `docs/implementation/PHASE0_PHASE1_ACCEPTANCE_MATRIX.md` diperbarui per kriteria setelah semua test lulus.
- Screenshot baru di `/tmp/opencode/secpat-phase1-browser`.

## 13. Rollout & rollback

- Tidak ada migrasi database baru; hanya relasi model dan endpoint.
- Perubahan dapat dirilis bertahap per irisan.
- Rollback: endpoint baru aditif; UI baru bisa dinonaktifkan dengan mengembalikan route/nav. Perubahan yang bersifat breaking hanya `DELETE /admin/devices/{device}` (alasan wajib), dan hanya dipakai dashboard; smoke/test diperbarui bersamaan.
- Tidak menyentuh data produksi; E2E memakai `security_patrol_e2e`.

## 14. Risiko

| Risiko | Mitigasi |
|---|---|
| Payload patroli besar (banyak event/media) memperlambat detail | Batasi event terbaru 500 dan muat media metadata saja; pagination bila perlu |
| Media `<img>` cross-origin gagal karena cookie | Uji di browser E2E; fallback tombol unduh; jika perlu fetch blob dengan `withCredentials` |
| Laporan SQL berbeda antar-DB | Test berjalan di PostgreSQL, sama seperti produksi |
| QR PDF di klien berbeda antar-browser | Uji unduhan di Chromium; PDF dibuat dari jsPDF, bukan print dialog |
| Form besar menambah kompleksitas | Pecah komponen form; validasi klien + server; unit test kontrak |
| E2E fixture patroli rumit | Perluas smoke bertahap; gunakan endpoint mobile yang sudah teruji |

## 15. Definisi selesai

- Ketujuh gap punya endpoint/UI yang berfungsi dan test otomatis.
- Smoke API dan browser E2E lulus tanpa error tak terduga.
- `npm test`, `npm run build`, dan `php artisan test` lulus.
- Matriks acceptance diperbarui: minimal 7 kriteria yang sebelumnya OPEN/PARTIAL menjadi PASS dengan bukti.
- Tidak ada data/credential production yang dipakai.
- Gap 8–10 tetap tercatat sebagai di luar lingkup.

## 16. Pertanyaan terbuka

Tidak ada yang menghalangi implementasi. Keputusan yang diambil sendiri:

- QR PNG/PDF dibuat di klien karena tidak ada GD/Imagick.
- CSV dibuat di server agar filter dan angka konsisten.
- Overview memakai satu endpoint agregat untuk mengurangi request dan memudahkan test.
- Detail patroli memakai endpoint admin baru, bukan memperluas response mobile guard.
