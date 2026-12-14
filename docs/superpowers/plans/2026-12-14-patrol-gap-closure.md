# Penutupan Celah Patroli (5 Prioritas) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Menutup lima celah operasional yang terverifikasi di kode aktual: push FCM, penegakan geofence + dwell, auto-refresh dashboard, retensi audit + laporan terjadwal, serta tombol darurat dan penanganan detail insiden di mobile.

**Architecture:** Lima alur kerja independen (A–E) yang bisa dieksekusi terpisah. Server tetap otoritatif untuk validasi patroli; mobile memberi umpan balik cepat dan mengirim data yang tidak bisa dilihat server (GPS fix, durasi dwell); dashboard hanya menambah polling yang sudah teruji di halaman lain.

**Tech Stack:** Laravel 13 + PostgreSQL (PHPUnit), Flutter + Riverpod/Bloc + Drift/SQLCipher (flutter_test), Vue 3 + TypeScript + Vite (Vitest).

**Spec:** `docs/prd/PROJECT_PLAN.md` dan `docs/features/` (README, backend/03–06, mobile/03–06, web/04–06). Celah yang ditutup didokumentasikan di bagian "Celah yang ditutup" tiap alur.

---

## Global Constraints

- Teks yang dilihat pengguna ditulis dalam bahasa Indonesia; jangan menampilkan nilai enum mentah (gunakan `formatStatusLabel`/polanya).
- Offline-first tetap: SQLite sebelum jaringan; jangan membuat fitur mobile yang wajib online kecuali FCM (push memang butuh jaringan).
- Jangan menambah dependensi Flutter/platform baru kecuali `firebase_core` + `firebase_messaging` (hanya di alur A, dan hanya jika kredensial Firebase tersedia). Server hanya memakai paket yang sudah ada (`Illuminate\Support\Facades\Http`).
- Perubahan skema/server/dashboard diperbolehkan; mobile tidak menambah kolom DB baru di plan ini.
- APK target `https://secpat.widify.cyou` (`--dart-define=SECPAT_API_BASE_URL=...`).
- Komentar minimal, masing-masing dengan alasan yang bermakna.
- Semua tes harus tetap lulus: server (`DB_HOST=127.0.0.1 php artisan test`), mobile (`flutter test`), dashboard (`npm run test`), dan analyzer/tsc bersih.
- Setiap task berakhir dengan commit terpisah.
- Jangan mengirim push, email, atau memanggil nomor darurat sungguhan saat tes; selalu inject fake.

## Prerequisites (external inputs)

- Alur A mobile butuh `google-services.json` + Firebase project dari pemilik sistem. Tanpa itu, task A3 ditandai **BLOCKED** dan hanya server (A1–A2) yang dieksekusi.
- Alur D laporan terjadwal butuh SMTP production (`MAIL_*`) dan alamat penerima (`REPORTS_OPERATIONS_RECIPIENTS`). Di dev/test, `Mail::fake()` dipakai.

## Review Focus

- GPS tidak tersedia / izin ditolak / akurasi 50 m: scan harus tetap bisa diproses bila checkpoint tidak mewajibkan GPS, dan hanya ditolak dengan pesan jelas bila diwajibkan atau di luar radius.
- Koordinat checkpoint null tapi `gps_required` true: jangan pernah melempar error 500; perlakukan sebagai konfigurasi belum lengkap dan tolak dengan kode jelas.
- `dwell_seconds` hilang dari perangkat lama: jika minimum 0 terima; jika minimum > 0 tolak dengan `MINIMUM_DWELL_NOT_MET`, bukan error 500.
- Perangkat tanpa `fcm_token` atau token mati: penerima tetap `queued`/`failed`, job tidak boleh crash dan tidak boleh menghalangi insiden tersimpan.
- Audit prune terhadap tabel besar: batched delete; `--dry-run` tidak menghapus apa pun.
- Polling di tab yang tersembunyi atau saat halaman di-unmount: tidak boleh ada request berulang setelah unmount.

---

# Alur A (Prioritas 1): Push FCM untuk Broadcast Urgent

**Celah yang ditutup:** `app/Jobs/DispatchUrgentIncidentPush.php` masih `TODO(FCM)` dan `mobile/lib/core/notifications/fcm_placeholder.dart` tidak pernah menerima pesan.

## Task A1: Abstraksi pengirim push di server

**Files:**
- Create: `apps/server/app/Support/Push/PushMessage.php`
- Create: `apps/server/app/Support/Push/PushSender.php`
- Create: `apps/server/app/Support/Push/LogPushSender.php`
- Create: `apps/server/app/Support/Push/FcmPushSender.php`
- Create: `apps/server/app/Support/Push/PushDeliveryException.php`
- Create: `apps/server/config/push.php`
- Modify: `apps/server/app/Providers/AppServiceProvider.php:19-24`
- Test: `apps/server/tests/Unit/Support/Push/FcmPushSenderTest.php`

**Interfaces:**
- Consumes: nothing.
- Produces:
  - `final readonly class PushMessage { public function __construct(public string $token, public string $title, public string $body, public array $data = [], public bool $highPriority = true) }`
  - `interface PushSender { public function send(PushMessage $message): ?string; }` — returns provider message id or null; throws `PushDeliveryException`.
  - `class LogPushSender implements PushSender` (default driver; writes `Log::info('push_message', ...)` and returns null).
  - `class FcmPushSender implements PushSender` (HTTP v1 via `Http::withToken(...)`).
  - Config keys: `push.driver` (`log`|`fcm`), `push.fcm.project_id`, `push.fcm.access_token`, `push.fcm.endpoint`.

- [ ] **Step 1: Write the failing test**

```php
// apps/server/tests/Unit/Support/Push/FcmPushSenderTest.php
namespace Tests\Unit\Support\Push;

use App\Support\Push\FcmPushSender;
use App\Support\Push\PushDeliveryException;
use App\Support\Push\PushMessage;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class FcmPushSenderTest extends TestCase
{
    public function test_sends_high_priority_data_message_to_the_device_token(): void
    {
        config([
            'push.fcm.project_id' => 'secpat-demo',
            'push.fcm.access_token' => 'test-token',
        ]);
        Http::fake([
            'fcm.googleapis.com/*' => Http::response(['name' => 'projects/secpat-demo/messages/42']),
        ]);

        $id = (new FcmPushSender())->send(new PushMessage(
            token: 'device-token',
            title: 'Insiden URGENT',
            body: 'Pagar timur rusak',
            data: ['incident_id' => 'inc-1', 'type' => 'urgent_incident'],
        ));

        $this->assertSame('42', $id);
        Http::assertSent(function ($request) {
            return $request['message']['token'] === 'device-token'
                && $request['message']['android']['priority'] === 'HIGH'
                && $request['message']['data']['incident_id'] === 'inc-1';
        });
    }

    public function test_throws_when_fcm_rejects_the_message(): void
    {
        config(['push.fcm.project_id' => 'secpat-demo', 'push.fcm.access_token' => 'test-token']);
        Http::fake(['fcm.googleapis.com/*' => Http::response(['error' => ['status' => 'UNREGISTERED']], 404)]);

        $this->expectException(PushDeliveryException::class);
        (new FcmPushSender())->send(new PushMessage('dead-token', 'T', 'B'));
    }
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/server && DB_HOST=127.0.0.1 php artisan test --filter=FcmPushSenderTest`
Expected: FAIL dengan `Class "App\Support\Push\FcmPushSender" not found`.

- [ ] **Step 3: Implement the classes and config**

`FcmPushSender::send()`:
- POST ke `https://fcm.googleapis.com/v1/projects/{project_id}/messages:send`.
- Body: `message.token`, `message.notification {title, body}`, `message.android.priority = 'HIGH'`, `message.data` (semua value di-cast string).
- Jika response gagal: `throw new PushDeliveryException($response->status(), $response->json('error.status'));`
- Jika sukses: `return basename((string) $response->json('name'));`

`LogPushSender::send()` mencatat `Log::info('push_message', ['token' => ..., 'title' => ...])` dan mengembalikan null.

`config/push.php`:

```php
return [
    'driver' => env('PUSH_DRIVER', 'log'),
    'fcm' => [
        'project_id' => env('FCM_PROJECT_ID'),
        'access_token' => env('FCM_ACCESS_TOKEN'),
    ],
];
```

Bind di `AppServiceProvider::register()`:

```php
$this->app->bind(\App\Support\Push\PushSender::class, fn () =>
    config('push.driver') === 'fcm'
        ? new \App\Support\Push\FcmPushSender()
        : new \App\Support\Push\LogPushSender());
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd apps/server && DB_HOST=127.0.0.1 php artisan test --filter=FcmPushSenderTest`
Expected: PASS (2 tests).

- [ ] **Step 5: Commit**

```bash
git add apps/server/app/Support/Push apps/server/config/push.php apps/server/app/Providers/AppServiceProvider.php apps/server/tests/Unit/Support/Push
git commit -m "feat(server): abstract push sender with FCM v1 driver"
```

## Task A2: Kirim push dari job urgent dan perbarui status penerima

**Files:**
- Modify: `apps/server/app/Jobs/DispatchUrgentIncidentPush.php:24-33`
- Test: `apps/server/tests/Feature/Mobile/UrgentPushDispatchTest.php`

**Interfaces:**
- Consumes: `PushSender`, `PushMessage` (Task A1).
- Produces: `DispatchUrgentIncidentPush::handle()` mengisi `incident_recipients.notification_status` (`sent`/`failed`), `provider_message_id`, `sent_at`.

- [ ] **Step 1: Write the failing test**

Gunakan fixture dari `tests/Feature/Mobile/IncidentTest.php` (prioritas URGENT + satpam on-duty) untuk membuat insiden urgent lewat API, lalu jalankan job dengan fake sender.

```php
// apps/server/tests/Feature/Mobile/UrgentPushDispatchTest.php
public function test_urgent_job_marks_recipients_sent_and_failed_by_token(): void
{
    // ... create guard with device (token 'tok-ok'), second recipient device without token
    $sender = new class implements \App\Support\Push\PushSender {
        public array $sent = [];
        public function send(\App\Support\Push\PushMessage $message): ?string
        {
            $this->sent[] = $message->token;
            if ($message->token === 'tok-dead') {
                throw new \App\Support\Push\PushDeliveryException(404, 'UNREGISTERED');
            }
            return 'msg-1';
        }
    };
    $this->app->instance(\App\Support\Push\PushSender::class, $sender);

    (new \App\Jobs\DispatchUrgentIncidentPush($incident->id))->handle();

    $this->assertSame('sent', $incident->recipients()->where('user_id', $guard->id)->value('notification_status'));
    $this->assertSame('failed', $incident->recipients()->where('user_id', $guard2->id)->value('notification_status'));
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/server && DB_HOST=127.0.0.1 php artisan test --filter=UrgentPushDispatchTest`
Expected: FAIL karena status masih `queued`.

- [ ] **Step 3: Implement the job body**

`handle(PushSender $sender)` (biarkan container meng-inject):
- Load `Incident::with('recipients.user.devices')->find($incidentId)`; return jika null.
- Untuk setiap recipient:
  - Ambil device aktif milik `$recipient->user` dengan `fcm_token` tidak null/kosong (utamakan `$recipient->device_id`).
  - Jika tidak ada token: `Log::info('urgent_push_skipped_no_token', ['user_id' => ...])` dan `continue` (biarkan `queued`).
  - `try { $id = $sender->send(new PushMessage($token, 'Insiden URGENT', $incident->title, ['incident_id' => $incident->id, 'type' => 'urgent_incident'])); } catch (PushDeliveryException $e) { update failed; continue; }`
  - Update `notification_status = 'sent'`, `provider_message_id = $id`, `sent_at = now()`.

- [ ] **Step 4: Run test to verify it passes**

Run: `cd apps/server && DB_HOST=127.0.0.1 php artisan test --filter=UrgentPushDispatchTest`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add apps/server/app/Jobs/DispatchUrgentIncidentPush.php apps/server/tests/Feature/Mobile/UrgentPushDispatchTest.php
git commit -m "feat(server): deliver urgent incident push and track recipient status"
```

## Task A3: FCM di mobile (BLOCKED tanpa kredensial Firebase)

**Files:**
- Modify: `apps/mobile/pubspec.yaml`
- Create: `apps/mobile/lib/core/notifications/fcm_service.dart`
- Modify: `apps/mobile/lib/app.dart:8, 309-312`
- Modify: `apps/mobile/android/app/build.gradle.kts`
- Create (owner-provided): `apps/mobile/android/app/google-services.json`
- Test: `apps/mobile/test/core/notifications/fcm_route_test.dart`

**Interfaces:**
- Consumes: endpoint `POST /api/v1/devices/fcm-token` (sudah ada), pull urgent di `app.dart`.
- Produces: `FcmRoute decideFcmRoute(Map<String, dynamic> data)` dengan hasil enum `FcmRoute { pullUrgent, openIncident, ignore }`.

- [ ] **Step 1: Write the failing test**

```dart
// apps/mobile/test/core/notifications/fcm_route_test.dart
test('payload urgent memicu pull, payload insiden membuka detail', () {
  expect(decideFcmRoute({'type': 'urgent_incident'}), FcmRoute.pullUrgent);
  expect(decideFcmRoute({'incident_id': 'abc'}), FcmRoute.openIncident);
  expect(decideFcmRoute({}), FcmRoute.ignore);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/mobile && flutter test test/core/notifications/fcm_route_test.dart`
Expected: FAIL (`decideFcmRoute` belum ada).

- [ ] **Step 3: Implement the pure route function and FCM wiring**

- Tambah `firebase_core` dan `firebase_messaging` di `pubspec.yaml`.
- `fcm_service.dart`: `init()` meminta izin, mendaftarkan `onTokenRefresh` → `PATCH` token lewat datasource yang ada, dan `onMessage`/`onMessageOpenedApp` → callback route.
- Gradle: daftarkan plugin `com.google.gms.google-services` di build Gradle root dengan `apply false` (versi mengikuti dokumentasi FlutterFire yang berlaku), lalu terapkan kondisional di `android/app/build.gradle.kts` **hanya** jika `google-services.json` ada:

```kotlin
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}
```

- `app.dart`: ganti `FcmPlaceholder.init()` dengan `FcmService.init()` hanya bila `const bool.fromEnvironment('SECPAT_FCM_ENABLED')`; selain itu tetap placeholder agar build tanpa Firebase tetap jalan.

- [ ] **Step 4: Run test + analyze**

Run: `cd apps/mobile && flutter test test/core/notifications/fcm_route_test.dart && flutter analyze`
Expected: PASS, `No issues found!`.

- [ ] **Step 5: Commit**

```bash
git add apps/mobile/pubspec.yaml apps/mobile/lib/core/notifications apps/mobile/lib/app.dart apps/mobile/android/app/build.gradle.kts apps/mobile/test/core/notifications
git commit -m "feat(mobile): FCM token registration and push routing"
```

---

# Alur B (Prioritas 2): Penegakan Geofence dan Minimum Dwell

**Celah yang ditutup:** `gps_radius_m`, `gps_required`, dan `minimum_dwell_seconds` tersimpan tetapi tidak pernah divalidasi.

## Task B1: Helper jarak koordinat di server

**Files:**
- Create: `apps/server/app/Support/Geo/Coordinates.php`
- Test: `apps/server/tests/Unit/Support/Geo/CoordinatesTest.php`

**Interfaces:**
- Produces: `Coordinates::haversineMeters(float $lat1, float $lon1, float $lat2, float $lon2): float`.

- [ ] **Step 1: Write the failing test**

```php
public function test_one_degree_of_latitude_is_about_111_km(): void
{
    $this->assertEqualsWithDelta(111_195, Coordinates::haversineMeters(0, 0, 1, 0), 200);
}

public function test_same_point_is_zero(): void
{
    $this->assertSame(0.0, Coordinates::haversineMeters(-7.05, 110.4, -7.05, 110.4));
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/server && DB_HOST=127.0.0.1 php artisan test --filter=CoordinatesTest`
Expected: FAIL (`Class ... not found`).

- [ ] **Step 3: Implement haversine**

Radius bumi `6371000.0` m; formula haversine standar dengan `sin`/`atan2`.

- [ ] **Step 4: Run test to verify it passes**

Run: `cd apps/server && DB_HOST=127.0.0.1 php artisan test --filter=CoordinatesTest`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add apps/server/app/Support/Geo apps/server/tests/Unit/Support/Geo
git commit -m "feat(server): add haversine coordinate helper"
```

## Task B2: Validasi geofence + dwell pada event scan

**Files:**
- Modify: `apps/server/app/Services/Mobile/EventIngestionService.php:256-318` (`scan()`)
- Test: `apps/server/tests/Feature/Mobile/CheckpointIntegrityTest.php`

**Interfaces:**
- Consumes: `Coordinates::haversineMeters` (B1), `Checkpoint` (`gps_required`, `gps_radius_m`, `latitude`, `longitude`), `PatrolSessionCheckpoint::minimum_dwell_seconds`.
- Produces: alasan validasi baru `GPS_REQUIRED`, `OUTSIDE_GEOFENCE`, `MINIMUM_DWELL_NOT_MET` pada `patrol_events.validation_reason`.

- [ ] **Step 1: Write the failing tests**

Di `CheckpointIntegrityTest extends MobileTestCase`, buat assignment seperti `SyncTest`, lalu sebelum patroli dimulai:

```php
$checkpoints[0]->forceFill([
    'latitude' => -7.0500, 'longitude' => 110.4000,
    'gps_required' => true, 'gps_radius_m' => 50,
])->save();
$route->checkpoints()->first()->forceFill(['minimum_dwell_seconds' => 30])->save();
```

Kirim event scan lewat `POST /api/v1/sync/push` dengan `data.gps` dan `data.dwell_seconds`:

```php
public function test_scan_without_gps_is_rejected_when_checkpoint_requires_it(): void
{
    // ... start patrol, push scan without gps
    ->assertJsonPath('results.0.status', 'rejected');
    $this->assertSame('GPS_REQUIRED', PatrolEvent::latest('created_at')->value('validation_reason'));
}

public function test_scan_outside_radius_is_rejected(): void
{
    // gps latitude -7.0510 (≈111 m away), accuracy 5
    // expect OUTSIDE_GEOFENCE
}

public function test_scan_before_minimum_dwell_is_rejected(): void
{
    // dwell_seconds 5, minimum 30 → MINIMUM_DWELL_NOT_MET
}

public function test_scan_with_gps_inside_radius_and_enough_dwell_is_accepted(): void
{
    // same coords, accuracy 5, dwell_seconds 31 → status accepted
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `cd apps/server && DB_HOST=127.0.0.1 php artisan test --filter=CheckpointIntegrityTest`
Expected: FAIL karena scan masih diterima.

- [ ] **Step 3: Implement validation at the top of `scan()`**

Setelah pengecekan urutan fixed dan sebelum transaksi yang menandai checkpoint `visited`:

```php
$checkpoint = Checkpoint::find($sessionCheckpoint->checkpoint_id);
$gps = is_array($data['data']['gps'] ?? null) ? $data['data']['gps'] : [];
$hasFix = isset($gps['latitude'], $gps['longitude']);
$reason = null;

if ($checkpoint?->gps_required && ! $hasFix) {
    $reason = 'GPS_REQUIRED';
} elseif ($hasFix && $checkpoint?->gps_radius_m !== null && $checkpoint->latitude !== null && $checkpoint->longitude !== null) {
    $distance = Coordinates::haversineMeters(
        (float) $gps['latitude'], (float) $gps['longitude'],
        (float) $checkpoint->latitude, (float) $checkpoint->longitude,
    );
    // Akurasi GPS perangkat dibatasi 30 m agar fix buruk tidak menghukum satpam.
    $tolerance = min((float) ($gps['accuracy_meters'] ?? 0), 30.0);
    if ($distance > (float) $checkpoint->gps_radius_m + $tolerance) {
        $reason = 'OUTSIDE_GEOFENCE';
    }
}

if ($reason === null && $sessionCheckpoint->minimum_dwell_seconds > 0) {
    $claimed = (int) ($data['data']['dwell_seconds'] ?? 0);
    if ($claimed < $sessionCheckpoint->minimum_dwell_seconds) {
        $reason = 'MINIMUM_DWELL_NOT_MET';
    }
}
```

Jika `$reason !== null`: persist event dengan `validation_reason => $reason`, `persistReceipt(..., 'rejected', ...)`, lalu `return $this->rejected($reason, 422, $event);` (pola sama dengan `FIXED_ROUTE_ORDER_VIOLATION`).

- [ ] **Step 4: Run tests to verify they pass**

Run: `cd apps/server && DB_HOST=127.0.0.1 php artisan test --filter=CheckpointIntegrityTest`
Expected: PASS (4 tests).

- [ ] **Step 5: Run the whole server suite**

Run: `cd apps/server && DB_HOST=127.0.0.1 php artisan test`
Expected: semua lulus (tes lama yang mengirim scan tanpa GPS/dwell hanya lulus jika checkpoint tes tidak mewajibkan GPS dan minimum dwell 0 — default memang 0/false).

- [ ] **Step 6: Commit**

```bash
git add apps/server/app/Services/Mobile/EventIngestionService.php apps/server/tests/Feature/Mobile/CheckpointIntegrityTest.php
git commit -m "feat(server): enforce checkpoint geofence and minimum dwell"
```

## Task B3: Fungsi geofence murni di mobile

**Files:**
- Create: `apps/mobile/lib/features/patrol/domain/geo_guard.dart`
- Test: `apps/mobile/test/features/patrol/domain/geo_guard_test.dart`

**Interfaces:**
- Produces:
  - `double distanceMeters(double lat1, double lon1, double lat2, double lon2)`
  - `String? geofenceIssue({required double? checkpointLat, required double? checkpointLon, required double? radiusM, required double? gpsLat, required double? gpsLon, double? accuracyM})` → pesan Indonesia atau null.

- [ ] **Step 1: Write the failing test**

```dart
test('menolak ketika di luar radius', () {
  final issue = geofenceIssue(
    checkpointLat: -7.05, checkpointLon: 110.4, radiusM: 50,
    gpsLat: -7.0510, gpsLon: 110.4, accuracyM: 5,
  );
  expect(issue, contains('di luar radius'));
});

test('menerima ketika di dalam radius', () {
  expect(geofenceIssue(
    checkpointLat: -7.05, checkpointLon: 110.4, radiusM: 50,
    gpsLat: -7.0501, gpsLon: 110.4, accuracyM: 5,
  ), isNull);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/mobile && flutter test test/features/patrol/domain/geo_guard_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

Rumus haversine sama dengan server; toleransi `min(accuracy ?? 0, 30)`. Pesan: `'Anda di luar radius checkpoint (${distance.round()} m, maks ${radius.round()} m).'` Jika `radiusM == null` atau koordinat checkpoint null → return null.

- [ ] **Step 4: Run test to verify it passes**

Run: `cd apps/mobile && flutter test test/features/patrol/domain/geo_guard_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add apps/mobile/lib/features/patrol/domain/geo_guard.dart apps/mobile/test/features/patrol/domain/geo_guard_test.dart
git commit -m "feat(mobile): pure geofence guard for checkpoint scans"
```

## Task B4: Ukur dwell dan blokir scan di luar radius di mobile

**Files:**
- Modify: `apps/mobile/lib/features/patrol/presentation/widgets/qr_scanner_widget.dart:320-390`
- Modify: `apps/mobile/lib/features/patrol/presentation/bloc/patrol_event.dart:50-95` (`RecordPatrolEventRequested`)
- Modify: `apps/mobile/lib/features/patrol/presentation/bloc/patrol_bloc.dart:130-150`
- Modify: `apps/mobile/lib/features/patrol/domain/repositories/patrol_repository.dart` (interface param)
- Modify: `apps/mobile/lib/features/patrol/data/repositories/patrol_repository_impl.dart:250-350`
- Modify: `apps/mobile/lib/features/sync/data/repositories/sync_repository_impl.dart:460-490`
- Test: `apps/mobile/test/features/patrol/presentation/bloc/patrol_bloc_scan_test.dart` (tambahkan kasus)

**Interfaces:**
- Consumes: `geofenceIssue` (B3), `Checkpoint.latitude/longitude/gpsRadiusM`.
- Produces: `RecordPatrolEventRequested.dwellSeconds` (int) → payload outbox `dwell_seconds` → event sync `data.dwell_seconds`.

- [ ] **Step 1: Write the failing bloc test**

Di `patrol_bloc_scan_test.dart`, tambahkan kasus: event `RecordPatrolEventRequested(..., dwellSeconds: 31)` menghasilkan payload outbox yang memuat `'dwell_seconds': 31`.

```dart
expect(capturedPayload['dwell_seconds'], 31);
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/mobile && flutter test test/features/patrol/presentation/bloc/patrol_bloc_scan_test.dart`
Expected: FAIL (field belum ada).

- [ ] **Step 3: Implement**

- `qr_scanner_widget.dart`: catat `final validatedAt = DateTime.now()` saat `ScanValid`; setelah `_captureLocation()`:

```dart
final issue = geofenceIssue(
  checkpointLat: valid.checkpoint.latitude,
  checkpointLon: valid.checkpoint.longitude,
  radiusM: valid.checkpoint.gpsRadiusM,
  gpsLat: position?.latitude,
  gpsLon: position?.longitude,
  accuracyM: position?.accuracy,
);
if (issue != null) {
  // Tampilkan dialog dan hentikan submit; satpam harus mendekat dulu.
  return;
}
final dwellSeconds = DateTime.now().difference(validatedAt).inSeconds;
```

- Kirim `dwellSeconds: dwellSeconds` di `RecordPatrolEventRequested`.
- Teruskan lewat repository → `outbox` payload → `sync_repository_impl` `data: {'dwell_seconds': payload['dwell_seconds']}` bila tidak null.

- [ ] **Step 4: Run tests + analyze**

Run: `cd apps/mobile && flutter test test/features/patrol && flutter analyze`
Expected: PASS, `No issues found!`.

- [ ] **Step 5: Commit**

```bash
git add apps/mobile/lib/features/patrol apps/mobile/lib/features/sync/data/repositories/sync_repository_impl.dart apps/mobile/test/features/patrol
git commit -m "feat(mobile): report dwell time and warn outside checkpoint radius"
```

---

# Alur C (Prioritas 3): Auto-refresh Dashboard

**Celah yang ditutup:** `DutyMonitorPage.vue` hanya memuat sekali (`onMounted(load)`), sedangkan `PatrolMonitorPage.vue` dan `OverviewPage.vue` sudah menyegarkan otomatis.

## Task C1: Helper polling yang sadar visibilitas

**Files:**
- Create: `apps/dashboard/src/lib/polling.ts`
- Test: `apps/dashboard/src/lib/polling.test.ts`

**Interfaces:**
- Produces: `startVisiblePolling(task: () => void | Promise<void>, intervalMs: number, options?: { isVisible?: () => boolean }): () => void`.

- [ ] **Step 1: Write the failing test**

```ts
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { startVisiblePolling } from './polling';

describe('startVisiblePolling', () => {
  beforeEach(() => vi.useFakeTimers());
  afterEach(() => vi.useRealTimers());

  it('hanya memanggil task saat halaman terlihat', async () => {
    let visible = true;
    const task = vi.fn();
    const stop = startVisiblePolling(task, 1000, { isVisible: () => visible });

    await vi.advanceTimersByTimeAsync(1000);
    expect(task).toHaveBeenCalledTimes(1);

    visible = false;
    await vi.advanceTimersByTimeAsync(1000);
    expect(task).toHaveBeenCalledTimes(1);

    stop();
    visible = true;
    await vi.advanceTimersByTimeAsync(1000);
    expect(task).toHaveBeenCalledTimes(1);
  });
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/dashboard && npx vitest run src/lib/polling.test.ts`
Expected: FAIL (`startVisiblePolling` belum ada).

- [ ] **Step 3: Implement**

```ts
export function startVisiblePolling(
  task: () => void | Promise<void>,
  intervalMs: number,
  options: { isVisible?: () => boolean } = {},
): () => void {
  const isVisible = options.isVisible ?? (() => document.visibilityState === 'visible');
  const timer = setInterval(() => {
    if (isVisible()) void task();
  }, intervalMs);
  return () => clearInterval(timer);
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd apps/dashboard && npx vitest run src/lib/polling.test.ts`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add apps/dashboard/src/lib/polling.ts apps/dashboard/src/lib/polling.test.ts
git commit -m "feat(dashboard): visible-aware polling helper"
```

## Task C2: Terapkan polling di Duty monitor

**Files:**
- Modify: `apps/dashboard/src/pages/admin/DutyMonitorPage.vue:1-43`

**Interfaces:**
- Consumes: `startVisiblePolling` (C1), `admin.list('/admin/duty-sessions', ...)`.

- [ ] **Step 1: Implement**

- Impor `onUnmounted` dan `startVisiblePolling`.
- Ubah `load(silent = false)` agar tidak menampilkan spinner saat polling.
- `onMounted`: `stopPolling = startVisiblePolling(() => load(true), 30_000); await load();`
- `onUnmounted(() => stopPolling?.());`
- Filter status tetap memicu `load()` manual.

- [ ] **Step 2: Verify**

Run: `cd apps/dashboard && npx vue-tsc --noEmit && npm run test`
Expected: tsc bersih, 165 tes lulus (164 + polling).

- [ ] **Step 3: Manual check**

Buka `/admin/duty-sessions`, pastikan tombol Segarkan tetap ada dan tabel diperbarui tiap 30 detik tanpa spinner.

- [ ] **Step 4: Commit**

```bash
git add apps/dashboard/src/pages/admin/DutyMonitorPage.vue
git commit -m "feat(dashboard): poll duty monitor every 30 seconds"
```

---

# Alur D (Prioritas 4): Retensi Audit Log dan Laporan Terjadwal

**Celah yang ditutup:** `audit_logs` tumbuh tanpa pembersihan; laporan operasi hanya bisa diunduh manual.

## Task D1: Perintah prune audit log

**Files:**
- Create: `apps/server/config/audit.php`
- Create: `apps/server/app/Console/Commands/PruneAuditLogs.php`
- Modify: `apps/server/routes/console.php`
- Test: `apps/server/tests/Feature/Admin/PruneAuditLogsTest.php`

**Interfaces:**
- Produces: `php artisan audit:prune {--days=} {--dry-run}`, config `audit.retention_days` (default 365).

- [ ] **Step 1: Write the failing test**

```php
public function test_prune_deletes_only_logs_older_than_retention(): void
{
    $old = AuditLog::create(['action' => 'test.old', 'created_at' => now()->subDays(400)]);
    $recent = AuditLog::create(['action' => 'test.recent', 'created_at' => now()->subDays(10)]);

    $this->artisan('audit:prune', ['--days' => 365])->assertSuccessful();

    $this->assertModelMissing($old);
    $this->assertModelExists($recent);
}

public function test_dry_run_deletes_nothing(): void
{
    $old = AuditLog::create(['action' => 'test.old', 'created_at' => now()->subDays(400)]);
    $this->artisan('audit:prune', ['--days' => 365, '--dry-run' => true])->assertSuccessful();
    $this->assertModelExists($old);
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/server && DB_HOST=127.0.0.1 php artisan test --filter=PruneAuditLogsTest`
Expected: FAIL (command tidak ada).

- [ ] **Step 3: Implement**

Command menghapus per batch 1000 (`AuditLog::where('created_at', '<', $cutoff)->limit(1000)->delete()` dalam loop), lalu mencetak jumlah. `--dry-run` hanya menghitung. Jadwalkan di `routes/console.php`:

```php
Schedule::command('audit:prune')->dailyAt('02:30');
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd apps/server && DB_HOST=127.0.0.1 php artisan test --filter=PruneAuditLogsTest`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add apps/server/config/audit.php apps/server/app/Console/Commands/PruneAuditLogs.php apps/server/routes/console.php apps/server/tests/Feature/Admin/PruneAuditLogsTest.php
git commit -m "feat(server): prune audit logs past retention"
```

## Task D2: Kirim laporan operasi mingguan lewat email

**Files:**
- Create: `apps/server/config/reports.php`
- Create: `apps/server/app/Mail/OperationsReportMail.php`
- Create: `apps/server/app/Console/Commands/SendOperationsReport.php`
- Modify: `apps/server/routes/console.php`
- Test: `apps/server/tests/Feature/Admin/SendOperationsReportTest.php`

**Interfaces:**
- Consumes: `OperationsReportService::build()` dan `toCsv()`.
- Produces: `php artisan reports:send-operations {--from=} {--to=}`; config `reports.operations.recipients` (array), `reports.operations.group_by`; `OperationsReportMail` dengan properti publik `string $csv` agar bisa diassert tes.

- [ ] **Step 1: Write the failing test**

```php
public function test_sends_weekly_operations_csv_to_configured_recipients(): void
{
    Mail::fake();
    config(['reports.operations.recipients' => ['supervisor@example.com']]);

    $this->artisan('reports:send-operations', ['--from' => '2026-12-01', '--to' => '2026-12-07'])
        ->assertSuccessful();

    Mail::assertSent(OperationsReportMail::class, fn ($mail) =>
        $mail->hasTo('supervisor@example.com')
        && str_contains($mail->csv, 'section,period,guard'));
}

public function test_skips_without_recipients(): void
{
    Mail::fake();
    config(['reports.operations.recipients' => []]);
    $this->artisan('reports:send-operations')->assertSuccessful();
    Mail::assertNothingSent();
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/server && DB_HOST=127.0.0.1 php artisan test --filter=SendOperationsReportTest`
Expected: FAIL.

- [ ] **Step 3: Implement**

- `OperationsReportMail`: `Mailable`, subject `'Laporan Operasi SecPat {from}–{to}'`, `attachData($csv, "operations-{$from}-{$to}.csv", ['mime' => 'text/csv'])`.
- Command: default rentang = 7 hari terakhir; jika recipients kosong cetak peringatan dan `return self::SUCCESS`.
- Jadwalkan: `Schedule::command('reports:send-operations')->weeklyOn(1, '06:00');`

- [ ] **Step 4: Run tests**

Run: `cd apps/server && DB_HOST=127.0.0.1 php artisan test --filter=SendOperationsReportTest`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add apps/server/config/reports.php apps/server/app/Mail apps/server/app/Console/Commands/SendOperationsReport.php apps/server/routes/console.php apps/server/tests/Feature/Admin/SendOperationsReportTest.php
git commit -m "feat(server): email weekly operations report"
```

---

# Alur E (Prioritas 5): Tombol Darurat Patroli dan Detail Insiden Mobile

**Celah yang ditutup:** layar patroli aktif tidak punya akses darurat; kegagalan memuat detail insiden menampilkan error mentah tanpa opsi coba lagi.

## Task E1: Tombol darurat yang bisa dipakai ulang

**Files:**
- Create: `apps/mobile/lib/core/emergency/emergency_action_button.dart`
- Modify: `apps/mobile/lib/features/patrol/presentation/screens/patrol_screen.dart:112-122`
- Test: `apps/mobile/test/core/emergency/emergency_action_button_test.dart`

**Interfaces:**
- Consumes: `EmergencyCallHelper`.
- Produces: `class EmergencyActionButton extends StatelessWidget { const EmergencyActionButton({super.key, this.helper}); final EmergencyCallHelper? helper; }`.

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('menampilkan konfirmasi lalu memanggil nomor darurat', (tester) async {
  String? launched;
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      appBar: AppBar(actions: [
        EmergencyActionButton(
          helper: EmergencyCallHelper(number: '110', launch: (uri) async => launched = uri),
        ),
      ]),
    ),
  ));

  await tester.tap(find.byTooltip('Panggil darurat'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Panggil'));
  await tester.pumpAndSettle();

  expect(launched, 'tel:110');
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/mobile && flutter test test/core/emergency/emergency_action_button_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

Widget `IconButton(icon: Icon(Icons.emergency), tooltip: 'Panggil darurat', onPressed: () => (helper ?? EmergencyCallHelper()).showAndCall(context))`.

Tambahkan `EmergencyActionButton()` sebagai aksi pertama `AppBar` di `patrol_screen.dart` (sebelum tombol Keluar).

- [ ] **Step 4: Run test + analyze**

Run: `cd apps/mobile && flutter test test/core/emergency && flutter analyze`
Expected: PASS, `No issues found!`.

- [ ] **Step 5: Commit**

```bash
git add apps/mobile/lib/core/emergency/emergency_action_button.dart apps/mobile/lib/features/patrol/presentation/screens/patrol_screen.dart apps/mobile/test/core/emergency/emergency_action_button_test.dart
git commit -m "feat(mobile): emergency call button on active patrol"
```

## Task E2: Pesan gagal muat detail insiden dengan aksi coba lagi

**Files:**
- Create: `apps/mobile/lib/features/incident/presentation/widgets/incident_detail_error.dart`
- Modify: `apps/mobile/lib/features/shell/presentation/screens/main_shell.dart:393-396`
- Test: `apps/mobile/test/features/incident/presentation/widgets/incident_detail_error_test.dart`

**Interfaces:**
- Produces: `void showIncidentDetailError(BuildContext context, {required VoidCallback onRetry})`.

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('menampilkan pesan ramah dan tombol coba lagi', (tester) async {
  var retried = 0;
  await tester.pumpWidget(MaterialApp(
    home: Builder(builder: (context) => Scaffold(
      body: TextButton(
        onPressed: () => showIncidentDetailError(context, onRetry: () => retried++),
        child: const Text('munculkan'),
      ),
    )),
  ));

  await tester.tap(find.text('munculkan'));
  await tester.pumpAndSettle();

  expect(find.text('Detail insiden belum bisa dimuat. Periksa koneksi lalu coba lagi.'), findsOneWidget);
  await tester.tap(find.text('Coba lagi'));
  await tester.pumpAndSettle();
  expect(retried, 1);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/mobile && flutter test test/features/incident/presentation/widgets/incident_detail_error_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

`showIncidentDetailError` memanggil `ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Detail insiden belum bisa dimuat. Periksa koneksi lalu coba lagi.'), action: SnackBarAction(label: 'Coba lagi', onPressed: onRetry)))`.

Ganti blok `catch` di `main_shell._openIncidentDetail` agar memakai helper ini (jangan menampilkan `$e` mentah) dengan `onRetry: () => _openIncidentDetail(placement)`.

- [ ] **Step 4: Run tests + analyze**

Run: `cd apps/mobile && flutter test test/features/incident && flutter analyze`
Expected: PASS, `No issues found!`.

- [ ] **Step 5: Commit**

```bash
git add apps/mobile/lib/features/incident/presentation/widgets/incident_detail_error.dart apps/mobile/lib/features/shell/presentation/screens/main_shell.dart apps/mobile/test/features/incident/presentation/widgets/incident_detail_error_test.dart
git commit -m "feat(mobile): retryable friendly error for incident detail"
```

---

## Final Verification

- [ ] `cd apps/server && DB_HOST=127.0.0.1 php artisan test` — semua lulus.
- [ ] `cd apps/mobile && flutter analyze && flutter test` — bersih dan lulus.
- [ ] `cd apps/dashboard && npx vue-tsc --noEmit && npm run test` — bersih dan lulus.
- [ ] Rebuild & deploy hanya bila diminta: dashboard via `infra/docker/compose.production.yaml` (`DASHBOARD_PORT=5175`, tag `pre-*` untuk rollback), APK dengan `--dart-define=SECPAT_API_BASE_URL=https://secpat.widify.cyou`.
- [ ] Seeder/perubahan server yang perlu masuk container: `docker cp` ke `security-patrol-api-1` sebelum migrate/seed.
