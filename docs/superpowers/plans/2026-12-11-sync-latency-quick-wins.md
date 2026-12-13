# Sync Latency Quick Wins Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the APK feel near real-time while online without weakening offline-first guarantees: adaptive push debounce, independent push/pull workers with WAL, one-off background sync on pause, and separate push/pull status in the UI.

**Architecture:** Keep the SQLite outbox + UUIDv7 + change-feed cursor as the source of truth. Split the single `syncAll` gate into independent `syncPush` and `syncPull` single-flights that `syncAll` runs concurrently, so a slow batch upload never blocks incoming server changes. Front the outbox with an urgency policy so critical duty/patrol transitions sync immediately while checkpoint/checklist bursts stay coalesced. Surface push backlog and pull failure separately instead of collapsing them into one green/red status.

**Tech Stack:** Flutter 3 / Dart, Drift + SQLCipher (SQLite), flutter_bloc, Workmanager 0.10.10, Dio.

**Spec:** `docs/superpowers/plans/2026-12-11-sync-latency-quick-wins.md` (this plan is the design record; it implements the approved items 1-4 of the sync-latency discussion).

## Global Constraints

- No new Flutter or platform dependencies.
- Offline-first must keep working: every write commits to SQLite + outbox before any network call.
- `syncAll()` must stay available for WorkManager and existing callers.
- User-facing copy is Indonesian.
- Dashboard/server are out of scope for this plan.
- No commits: the working tree contains several in-flight uncommitted changes and the owner has not asked to commit. Verify with targeted diffs and test runs.
- Mobile verification commands: `cd apps/mobile && flutter test` and `flutter analyze`.

## Review Focus

- A deferred sync must still run exactly once after a burst, never zero times because a timer was cancelled; an immediate urgency must cancel the queued debounce instead of leaving it to fire again.
- A pull request that arrives while a pull is running must produce one more pull cycle, or the newest server changes are lost.
- A stale server echo must not overwrite a patrol session that still has a pending outbox entry.
- Concurrent push and pull must not process the same outbox entry twice.
- `onPause` must decide from SQLite (outbox + pending uploads), not from a bloc state that may not have caught up.
- A successful push must never mask a failed pull: the UI must show both facts.
- SQLCipher `PRAGMA key` must stay the first pragma; WAL/busy-timeout must come after it or the database fails to open.
- One-off background work must not be scheduled on logout or when the outbox is empty.
- The banner must not hide a pending push behind a pull error, or a pull error behind a pending push.
- A disconnected network must read as `SyncStatus.offline`, not as a generic `SyncStatus.error`.

---

### Task 1: Adaptive sync urgency for bloc-driven pushes

**Files:**
- Create: `apps/mobile/lib/features/sync/domain/sync_urgency.dart`
- Create: `apps/mobile/test/features/sync/domain/sync_urgency_test.dart`
- Modify: `apps/mobile/lib/app.dart:269-316`
- Modify: `apps/mobile/lib/features/face_verification/domain/usecases/record_face_verification_usecase.dart`
- Test: `apps/mobile/test/features/face_verification/domain/usecases/record_face_verification_usecase_test.dart`

**Interfaces:**
- Produces: `enum SyncUrgency { immediate, debounced }`
- Produces: `const Duration syncBatchDebounce = Duration(milliseconds: 1500);`
- Produces: `SyncUrgency urgencyForDutyState(DutyState state)` and `SyncUrgency urgencyForPatrolState(PatrolState state, {PatrolState? previous})`
- Consumes: `DutyState` subclasses (`DutyActive`, `DutyCompleted`) and `PatrolState` subclasses (`PatrolActive`, `PatrolCompleted`, `PatrolError`).
- Produces: `RecordFaceVerificationUseCase(FaceVerificationRepository, {void Function()? onRecorded})`.

- [ ] **Step 1: Write the failing test**

```dart
// apps/mobile/test/features/sync/domain/sync_urgency_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_state.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_state.dart';
import 'package:secpat_mobile/features/sync/domain/sync_urgency.dart';

void main() {
  test('check-in/check-out langsung dikirim', () {
    expect(urgencyForDutyState(const DutyActive()), SyncUrgency.immediate);
    expect(urgencyForDutyState(const DutyCompleted()), SyncUrgency.immediate);
  });

  test('muat daftar jadwal tetap di-debounce', () {
    expect(urgencyForDutyState(const DutyInitial()), SyncUrgency.debounced);
    expect(urgencyForDutyState(const SchedulesLoaded()), SyncUrgency.debounced);
  });

  test('selesai patroli langsung dikirim', () {
    expect(urgencyForPatrolState(const PatrolCompleted()), SyncUrgency.immediate);
  });

  test('transisi masuk PatrolActive = mulai patroli, langsung dikirim', () {
    expect(
      urgencyForPatrolState(
        const PatrolActive(),
        previous: const PatrolNotStarted(),
      ),
      SyncUrgency.immediate,
    );
  });

  test('PatrolActive berulang (scan checkpoint) tetap di-debounce', () {
    expect(
      urgencyForPatrolState(
        const PatrolActive(),
        previous: const PatrolActive(),
      ),
      SyncUrgency.debounced,
    );
  });

  test('error dan state lain tetap di-debounce', () {
    expect(urgencyForPatrolState(const PatrolError('x')), SyncUrgency.debounced);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/mobile && flutter test test/features/sync/domain/sync_urgency_test.dart`
Expected: FAIL — `sync_urgency.dart` does not exist.

- [ ] **Step 3: Implement the policy**

```dart
// apps/mobile/lib/features/sync/domain/sync_urgency.dart
import '../../duty/presentation/bloc/duty_state.dart';
import '../../patrol/presentation/bloc/patrol_state.dart';

enum SyncUrgency { immediate, debounced }

/// High-frequency checkpoint/checklist emissions are coalesced; duty and
/// completion transitions are worth an immediate request.
const Duration syncBatchDebounce = Duration(milliseconds: 1500);

SyncUrgency urgencyForDutyState(DutyState state) {
  if (state is DutyActive || state is DutyCompleted) return SyncUrgency.immediate;
  return SyncUrgency.debounced;
}

SyncUrgency urgencyForPatrolState(PatrolState state, {PatrolState? previous}) {
  // PatrolActive is re-emitted after every recorded checkpoint, so only the
  // transition INTO it (from a non-active state) means "patrol started".
  if (state is PatrolActive && previous is! PatrolActive) {
    return SyncUrgency.immediate;
  }
  if (state is PatrolCompleted) return SyncUrgency.immediate;
  return SyncUrgency.debounced;
}
```

- [ ] **Step 4: Wire it into `app.dart`**

Track the previous patrol state so start transitions are distinguishable:

```dart
PatrolState? _lastPatrolState;

_dutySyncSubscription =
    _dutyBloc.stream.listen((state) => _requestSync(urgencyForDutyState(state)));
_patrolSyncSubscription = _patrolBloc.stream.listen((state) {
  final previous = _lastPatrolState;
  _lastPatrolState = state;
  _requestSync(urgencyForPatrolState(state, previous: previous));
});
// Incident creation/acknowledgement is a critical, low-frequency event.
_incidentSyncSubscription =
    _incidentBloc.stream.listen((_) => _requestSync(SyncUrgency.immediate));
```

Change the debounce entry point:

```dart
void _requestSync([SyncUrgency urgency = SyncUrgency.debounced]) {
  if (!widget.autoSync) return;
  if (_authBloc.state is! Authenticated) return;

  if (urgency == SyncUrgency.immediate) {
    // Drop a queued debounce so it cannot fire a redundant sync afterwards.
    _syncDebounce?.cancel();
    _requestSyncNow();
    return;
  }

  _syncDebounce?.cancel();
  _syncDebounce = Timer(syncBatchDebounce, _requestSyncNow);
}
```

Add the import `package:secpat_mobile/features/sync/domain/sync_urgency.dart`, the `_incidentSyncSubscription` field, and cancel it in `dispose()`.

Face verification is recorded through `_recordFaceVerificationUseCase`, which is handed to the profile screen rather than driven by a bloc. Give it an immediate trigger instead of waiting for the 60 s pull:

- [ ] **Step 5a: Write the failing face use-case test**

```dart
test('onRecorded dipanggil setelah hasil wajah tersimpan', () async {
  var calls = 0;
  final useCase = RecordFaceVerificationUseCase(
    _FakeFaceRepository(),
    onRecorded: () => calls++,
  );

  await useCase(_params);

  expect(calls, 1);
});
```

- [ ] **Step 5b: Implement and wire**

```dart
class RecordFaceVerificationUseCase {
  final FaceVerificationRepository _repository;
  final void Function()? _onRecorded;

  RecordFaceVerificationUseCase(this._repository, {void Function()? onRecorded})
      : _onRecorded = onRecorded;

  Future<String> call(FaceVerificationParams params) async {
    final id = await _repository.record(params);
    _onRecorded?.call();
    return id;
  }
}
```

In `app.dart`: `_recordFaceVerificationUseCase = RecordFaceVerificationUseCase(repo, onRecorded: _requestSyncNow);`.

- [ ] **Step 6: Run tests**

Run: `cd apps/mobile && flutter test test/features/sync/domain/sync_urgency_test.dart test/features/face_verification/domain/usecases/record_face_verification_usecase_test.dart && flutter analyze`
Expected: PASS and no analyzer issues.

---

### Task 2: SQLite WAL + busy timeout for concurrent readers/writers

**Files:**
- Modify: `apps/mobile/lib/core/security/sqlcipher_helper.dart:35-48`
- Create: `apps/mobile/test/core/security/sqlite_pragmas_test.dart`

**Interfaces:**
- Produces: `void applySqlitePragmas(dynamic database)`
- Consumes: an already-keyed SQLCipher connection.

- [ ] **Step 1: Write the failing test**

```dart
// apps/mobile/test/core/security/sqlite_pragmas_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/security/sqlcipher_helper.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('WAL dan busy_timeout aktif setelah pragma diterapkan', () async {
    final dir = await Directory.systemTemp.createTemp('secpat_pragma');
    final db = sqlite3.open('${dir.path}/plain.db');
    addTearDown(() {
      db.dispose();
      dir.deleteSync(recursive: true);
    });

    applySqlitePragmas(db);

    expect(db.select('PRAGMA journal_mode').single['journal_mode'], 'wal');
    expect(db.select('PRAGMA busy_timeout').single['timeout'], 5000);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/mobile && flutter test test/core/security/sqlite_pragmas_test.dart`
Expected: FAIL — `applySqlitePragmas` is not defined.

- [ ] **Step 3: Implement the pragmas**

```dart
// in sqlcipher_helper.dart
/// Must run AFTER `PRAGMA key` on an encrypted database.
void applySqlitePragmas(dynamic database) {
  database.execute('PRAGMA journal_mode = WAL');
  database.execute('PRAGMA synchronous = NORMAL');
  database.execute('PRAGMA busy_timeout = 5000');
}
```

Update `openEncryptedDatabase` setup to keep `key` first:

```dart
setup: (database) {
  database.execute("PRAGMA key = '$key'");
  database.execute('PRAGMA foreign_keys = ON');
  applySqlitePragmas(database);
},
```

- [ ] **Step 4: Run tests**

Run: `cd apps/mobile && flutter test test/core/security/sqlite_pragmas_test.dart && flutter analyze`
Expected: PASS and no analyzer issues.

---

### Task 3: Independent push and pull workers

**Files:**
- Modify: `apps/mobile/lib/features/sync/domain/repositories/sync_repository.dart`
- Modify: `apps/mobile/lib/features/sync/data/repositories/sync_repository_impl.dart:105-176`
- Modify: `apps/mobile/lib/core/background/sync_worker.dart:19-24`
- Create: `apps/mobile/test/features/sync/data/repositories/sync_repository_parallel_test.dart`
- Create: `apps/mobile/test/core/background/run_sync_once_test.dart`

**Interfaces:**
- Produces: `Future<SyncResult> syncPush()` and `Future<SyncResult> syncPull()` on `SyncRepository`.
- Produces: `SyncResult mergeSyncResults(SyncResult push, SyncResult pull)` in `sync_repository.dart`.
- `syncAll()` keeps its signature and runs both concurrently.

- [ ] **Step 1: Write the failing repository test**

```dart
// apps/mobile/test/features/sync/data/repositories/sync_repository_parallel_test.dart
// Extract seedCheckpointOutbox + the fake remote from
// sync_repository_batch_test.dart into sync_test_helpers.dart and import it
// from both tests instead of duplicating them.
test('pull selesai walau push masih menunggu respons', () async {
  final pushGate = Completer<void>();
  remote.pushGate = pushGate;
  await seedCheckpointOutbox(db, 'ob-1');

  final sync = repository.syncAll();
  await remote.pullCalled.future;          // pull must start first
  expect(remote.pullCalls, 1);

  pushGate.complete();
  await sync;
});

test('kegagalan pull tidak menutupi hasil push', () async {
  remote.failPull = true;
  await seedCheckpointOutbox(db, 'ob-1');

  final result = await repository.syncAll();

  expect(result.synced, 1);
  expect(result.pullFailed, isTrue);
  expect(result.pullError, isNotEmpty);
});

test('dua syncPush bersamaan: yang kedua alreadyRunning', () async {
  remote.pushGate = Completer<void>();
  await seedCheckpointOutbox(db, 'ob-1');

  final first = repository.syncPush();
  final second = await repository.syncPush();
  expect(second.alreadyRunning, isTrue);

  remote.pushGate!.complete();
  await first;
});

test('permintaan pull saat pull berjalan dijalankan sekali lagi', () async {
  remote.pullGate = Completer<void>();
  final first = repository.syncPull();
  await remote.pullStarted.future;

  final second = await repository.syncPull();
  expect(second.alreadyRunning, isTrue);

  remote.pullGate!.complete();
  await first;
  expect(remote.pullCalls, 2); // siklus awal + satu siklus susulan
});
```

- [ ] **Step 1b: Write the failing stale-echo test**

```dart
// in sync_pull_processor_test.dart
test('pull tidak menimpa sesi PatrolActive yang masih punya outbox pending', () async {
  await database.into(database.routes).insert(RoutesCompanion.insert(
        id: 'route-1', code: 'R1', name: 'Route 1',
        sequenceMode: 'fixed', createdByUserId: 'admin',
        selfieChallenges: const Value('["cp-1"]'),
      ));
  await database.into(database.patrolSessions).insert(PatrolSessionsCompanion.insert(
        id: 'local-session-1', dutySessionId: 'duty-1', guardUserId: 'guard-1',
        assignmentId: 'assignment-1', routeId: 'route-1',
        routeVersionSnapshot: 1, sequenceModeSnapshot: 'fixed', status: 'active',
      ));
  await database.syncStateDao.setSyncState(
    'patrol_id_map', '{"local-session-1":"server-1"}');
  await database.outboxDao.insertOutbox(OutboxCompanion.insert(
        id: 'ob-complete', eventType: 'patrol.complete',
        payloadJson: '{"patrol_session_id":"local-session-1"}',
        idempotencyKey: 'idem-complete', status: const Value('pending'),
        attempts: const Value(0), createdAt: DateTime.now().toUtc(),
      ));

  await SyncPullProcessor(database).apply(const [
    {
      'entity_type': 'patrol_session',
      'entity_id': 'server-1',
      'operation': 'upsert',
      'payload': {
        'id': 'server-1',
        'route_id': 'route-1',
        'selfie_challenges': ['cp-9'],
      },
    },
  ]);

  final route = await (database.select(database.routes)
        ..where((t) => t.id.equals('route-1')))
      .getSingle();
  expect(route.selfieChallenges, '["cp-1"]');
});
```

- [ ] **Step 2: Write the failing worker test**

```dart
// apps/mobile/test/core/background/run_sync_once_test.dart
class _FakeRepo implements SyncRepository { /* only syncAll returns result */ }

test('pull gagal -> worker minta retry', () async {
  final ok = await runSyncOnce(_FakeRepo(
    const SyncResult(pullFailed: true, pullError: 'offline'),
  ));
  expect(ok, isFalse);
});

test('semua sukses -> worker selesai', () async {
  final ok = await runSyncOnce(_FakeRepo(const SyncResult(synced: 1)));
  expect(ok, isTrue);
});
```

- [ ] **Step 3: Run tests to verify they fail**

Run: `cd apps/mobile && flutter test test/features/sync/data/repositories/sync_repository_parallel_test.dart test/core/background/run_sync_once_test.dart`
Expected: FAIL — `syncPush`/`syncPull` are not defined; `runSyncOnce` returns true on pull failure.

- [ ] **Step 4: Add the interface and merge helper**

In `sync_repository.dart`:

```dart
Future<SyncResult> syncPush();
Future<SyncResult> syncPull();
```

and top-level:

```dart
SyncResult mergeSyncResults(SyncResult push, SyncResult pull) => SyncResult(
      total: push.total,
      synced: push.synced,
      rejected: push.rejected,
      retryable: push.retryable,
      alreadyRunning: push.alreadyRunning && pull.alreadyRunning,
      pullFailed: pull.pullFailed,
      pullError: pull.pullError,
    );
```

- [ ] **Step 5: Split the implementation**

Rename `bool _syncing` to `bool _pushing` and add `bool _pulling = false;`.

```dart
@override
Future<SyncResult> syncAll() async {
  final results = await Future.wait([syncPush(), syncPull()]);
  return mergeSyncResults(results[0], results[1]);
}

@override
Future<SyncResult> syncPush() async {
  if (_pushing) {
    _syncRequestedAgain = true;
    return const SyncResult(alreadyRunning: true);
  }

  _pushing = true;
  try {
    SyncResult result;
    do {
      _syncRequestedAgain = false;
      result = await _syncAllOnce();
    } while (_syncRequestedAgain);

    await _processMediaUploads();
    return result;
  } finally {
    _pushing = false;
  }
}

@override
Future<SyncResult> syncPull() async {
  if (_pulling) {
    // A pull that just started may not include changes committed after it
    // began; run one more cycle instead of dropping the request.
    _pullRequestedAgain = true;
    return const SyncResult(alreadyRunning: true);
  }

  _pulling = true;
  try {
    SyncResult result;
    do {
      _pullRequestedAgain = false;
      result = await _syncPullOnce();
    } while (_pullRequestedAgain);

    return result;
  } finally {
    _pulling = false;
  }
}

Future<SyncResult> _syncPullOnce() async {
  final pullCoordinator = _pullCoordinator;
  if (pullCoordinator != null) {
    try {
      await pullCoordinator.syncPull(
        recoverFromExpiredCursor: () => pullCoordinator.recoverFromExpiredCursor(),
      );
    } catch (e) {
      return SyncResult(pullFailed: true, pullError: friendlyErrorMessage(e));
    }
  }

  final urgentIncidentPuller = _urgentIncidentPuller;
  if (urgentIncidentPuller != null) {
    try {
      await urgentIncidentPuller();
    } catch (_) {
      // Urgent pull failures don't fail the sync
    }
  }

  return const SyncResult();
}
```

Add `bool _pullRequestedAgain = false;` next to `_syncRequestedAgain`.

**Echo-overwrite rule (bounded scope):** only `patrol_session` is a locally mutable projection fed by the change feed. Before applying it, skip when the mapped local session still has a pending outbox entry:

```dart
// sync_pull_processor.dart, in _applyPatrolSession after resolving `active`:
final pending = await _db.outboxDao.getPendingOutbox(limit: 200);
final hasPending = pending.any((entry) => entry.payloadJson.contains(active.id));
if (hasPending) return; // server echo is stale until the outbox drains
```

`buildings`, `zones`, `checkpoints`, `routes`, `route_checkpoints`, `shifts`, `schedules`, `assignments`, `qr_keys` are server-owned and are never written to the outbox, so `insertOnConflictUpdate` on their server id is already idempotent. Incidents are not applied by this processor. The duplicate-row risk is therefore limited to `patrol_session`, which is guarded by requiring an existing `patrol_id_map` entry before any update.

Extract the existing media-upload `try/catch` block into `Future<void> _processMediaUploads()`; it moves from the old pull-then-media sequence into `syncPush`.

- [ ] **Step 6: Make the background worker retry on pull failure**

In `sync_worker.dart`:

```dart
Future<bool> runSyncOnce(SyncRepository repository) async {
  try {
    final result = await repository.syncAll();
    return result.retryable == 0 && !result.pullFailed;
  } catch (_) {
    return false;
  }
}
```

- [ ] **Step 7: Run tests**

Run: `cd apps/mobile && flutter test && flutter analyze`
Expected: all tests pass, including the existing `sync_all_usecase_test` and `phase2_integration_test`, and no analyzer issues. Update any test that assumed push-before-pull ordering to assert the parallel contract instead (the `phase2_integration_test` fake needs the `pullGate`/`pullStarted` hooks used above).

---

### Task 3b: One-off background sync when the app pauses

**Files:**
- Modify: `apps/mobile/lib/core/background/sync_worker.dart:59-92`
- Modify: `apps/mobile/lib/app.dart:287, 320-345`
- Create: `apps/mobile/test/core/background/sync_worker_policy_test.dart`

**Interfaces:**
- Produces: `const syncOneOffTaskName = 'sync-once';`
- Produces: `Future<void> registerOneTimeSync();`
- Produces: `bool shouldScheduleBackgroundSync({required bool authenticated, required int pendingCount});`
- Produces: `Future<bool> hasPendingWork(AppDatabase database);` (reads the outbox and pending media uploads directly; never trusts a possibly stale bloc state)

- [ ] **Step 1: Write the failing policy test**

```dart
// apps/mobile/test/core/background/sync_worker_policy_test.dart
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/background/sync_worker.dart';
import 'package:secpat_mobile/core/database/app_database.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test('jadwalkan saat login dan ada outbox tertunda', () {
    expect(shouldScheduleBackgroundSync(authenticated: true, pendingCount: 2), isTrue);
  });

  test('tidak jadwalkan saat logout atau outbox kosong', () {
    expect(shouldScheduleBackgroundSync(authenticated: false, pendingCount: 2), isFalse);
    expect(shouldScheduleBackgroundSync(authenticated: true, pendingCount: 0), isFalse);
  });

  test('hasPendingWork membaca outbox langsung dari SQLite', () async {
    final db = AppDatabase.forTesting();
    addTearDown(db.close);
    expect(await hasPendingWork(db), isFalse);

    await db.outboxDao.insertOutbox(OutboxCompanion.insert(
      id: 'ob-1',
      eventType: 'patrol.checkpoint',
      payloadJson: '{}',
      idempotencyKey: 'idem-1',
      status: const Value('pending'),
      attempts: const Value(0),
      createdAt: DateTime.now().toUtc(),
    ));

    expect(await hasPendingWork(db), isTrue);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/mobile && flutter test test/core/background/sync_worker_policy_test.dart`
Expected: FAIL — `shouldScheduleBackgroundSync` is not defined.

- [ ] **Step 3: Implement registration and policy**

```dart
const syncOneOffTaskName = 'sync-once';

bool shouldScheduleBackgroundSync({
  required bool authenticated,
  required int pendingCount,
}) => authenticated && pendingCount > 0;

Future<bool> hasPendingWork(AppDatabase database) async {
  if (await database.outboxDao.getPendingCount() > 0) return true;
  final uploads = await database.outboxUploadsDao.getPendingUploads(limit: 1);
  return uploads.isNotEmpty;
}

Future<void> registerOneTimeSync() async {
  if (!Platform.isAndroid) return;

  await Workmanager().registerOneOffTask(
    syncOneOffTaskName,
    syncTaskName,
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingWorkPolicy.replace,
    backoffPolicy: BackoffPolicy.exponential,
    backoffPolicyDelay: const Duration(minutes: 1),
  );
}
```

Also extend `cancelSyncWorkManager()` so logout clears the one-off task:

```dart
await Workmanager().cancelByUniqueName(syncPeriodicTaskName);
await Workmanager().cancelByUniqueName(syncOneOffTaskName);
```

- [ ] **Step 4: Wire lifecycle in `app.dart`**

```dart
Future<void> _scheduleBackgroundSync() async {
  if (_authBloc.state is! Authenticated) return;
  if (!await hasPendingWork(widget.database)) return;
  await registerOneTimeSync();
}

// onPause fires before onDetach on Android; registering in both would call the
// WorkManager platform channel twice for the same transition.
_lifecycle = AppLifecycleListener(
  onResume: _requestSyncNow,
  onPause: () => unawaited(_scheduleBackgroundSync()),
);
```

- [ ] **Step 5: Run tests**

Run: `cd apps/mobile && flutter test test/core/background/sync_worker_policy_test.dart && flutter analyze`
Expected: PASS and no analyzer issues.

---

### Task 4: Separate push backlog and pull failure in the UI

**Files:**
- Create: `apps/mobile/lib/features/sync/domain/usecases/sync_push_usecase.dart`
- Create: `apps/mobile/lib/features/sync/domain/usecases/sync_pull_usecase.dart`
- Modify: `apps/mobile/lib/features/sync/presentation/bloc/sync_event.dart`
- Modify: `apps/mobile/lib/features/sync/presentation/bloc/sync_state.dart`
- Modify: `apps/mobile/lib/features/sync/presentation/bloc/sync_bloc.dart:96-160`
- Modify: `apps/mobile/lib/core/sync/connectivity_sync_binder.dart`
- Modify: `apps/mobile/lib/app.dart`
- Modify: `apps/mobile/lib/features/shell/presentation/widgets/sync_banner.dart`
- Modify: `apps/mobile/lib/features/shell/presentation/widgets/sync_status_action.dart`
- Test: `apps/mobile/test/features/sync/presentation/bloc/sync_bloc_test.dart`
- Test: `apps/mobile/test/features/shell/presentation/widgets/sync_banner_test.dart`
- Test: `apps/mobile/test/core/sync/connectivity_sync_binder_test.dart`
- Create: `apps/mobile/test/features/shell/presentation/widgets/sync_status_action_test.dart`

**Interfaces:**
- Produces on `SyncState`: `bool pullFailed`, `String? pullError`, `DateTime? lastPulledAt` (all default false/null), included in `copyWith` and `props`.
- Produces: `SyncConnectivityChanged(bool connected)` event.
- Produces: `SyncPushUseCase.call()` and `SyncPullUseCase.call()`.
- Consumes: `SyncResult.pullFailed` / `SyncResult.pullError` from Task 3.
- Consumes: `ConnectivitySyncBinder(..., onConnectionChanged: (bool connected) {})`.

- [ ] **Step 1: Write the failing bloc tests**

```dart
test('pull gagal: status error tetapi hasil push tetap tersimpan', () async {
  final push = _FakePushUseCase(const SyncResult(total: 1, synced: 1));
  final pull = _FakePullUseCase(
    const SyncResult(pullFailed: true, pullError: 'Koneksi lambat.'),
  );
  final bloc = SyncBloc(
    syncPushUseCase: push,
    syncPullUseCase: pull,
    getPendingCount: () async => 0,
  );
  addTearDown(bloc.close);

  bloc.add(SyncRequested());
  final states = await bloc.stream.take(2).toList();

  expect(states[1].status, SyncStatus.error);
  expect(states[1].result.synced, 1);
  expect(states[1].pullFailed, isTrue);
  expect(states[1].pullError, 'Koneksi lambat.');
  expect(states[1].message, contains('Data belum diperbarui'));
});

test('pending count diperbarui setelah push, sebelum pull selesai', () async {
  final pullGate = Completer<void>();
  final pull = _GatePullUseCase(pullGate);
  final bloc = SyncBloc(
    syncPushUseCase: _FakePushUseCase(const SyncResult(total: 2, synced: 2)),
    syncPullUseCase: pull,
    getPendingCount: () async => 3,
  );
  addTearDown(bloc.close);

  bloc.add(SyncRequested());
  final intermediate = await bloc.stream.firstWhere(
    (state) => state.pendingCount == 3 && state.status == SyncStatus.inProgress,
  );
  expect(intermediate.pullFailed, isFalse);

  pullGate.complete();
});

test('pull berikutnya yang sukses menghapus pullFailed', () async {
  // Start from a state with pullFailed: true (SyncStateChanged), run a
  // successful sync, expect the emitted state to have pullFailed == false.
});

test('koneksi putus memetakan SyncStatus.offline, bukan error', () async {
  final bloc = SyncBloc(/* fakes */);
  addTearDown(bloc.close);

  bloc.add(const SyncConnectivityChanged(false));
  expect(await bloc.stream.first, isA<SyncState>().having(
    (state) => state.status, 'status', SyncStatus.offline));

  bloc.add(const SyncConnectivityChanged(true));
  expect(await bloc.stream.first, isA<SyncState>().having(
    (state) => state.status, 'status', SyncStatus.idle));
});
```

- [ ] **Step 2: Write the failing banner/action tests**

```dart
testWidgets('menampilkan antrean push dan kegagalan pull sekaligus', (tester) async {
  final bloc = _MockSyncBloc();
  const state = SyncState(
    status: SyncStatus.error,
    pendingCount: 2,
    pullFailed: true,
    pullError: 'Server lambat',
  );
  whenListen(bloc, Stream<SyncState>.value(state), initialState: state);

  await tester.pumpWidget(_wrap(bloc));
  await tester.pump();

  expect(find.textContaining('2 data belum terkirim'), findsOneWidget);
  expect(find.textContaining('Pembaruan server tertunda'), findsOneWidget);
  expect(find.textContaining('Server lambat'), findsOneWidget);
});

testWidgets('pull gagal tanpa antrean push menampilkan data server tertunda', (tester) async {
  // SyncState(status: error, pullFailed: true, pullError: 'Koneksi lambat')
  // expect find.textContaining('Data server tertunda')
});

testWidgets('ikon status membedakan antrean push dan pull gagal', (tester) async {
  // pendingCount 1 -> Icons.cloud_upload
  // pullFailed true, pending 0 -> Icons.cloud_off
});
```

- [ ] **Step 3: Run tests to verify they fail**

Run: `cd apps/mobile && flutter test test/features/sync/presentation/bloc/sync_bloc_test.dart test/features/shell/presentation/widgets/sync_banner_test.dart test/features/shell/presentation/widgets/sync_status_action_test.dart`
Expected: FAIL — `pullFailed`/`pullError` are not defined, and the new copy is absent.

- [ ] **Step 4: Extend `SyncState`**

```dart
final bool pullFailed;
final String? pullError;
final DateTime? lastPulledAt;
```

`copyWith` uses the existing `_sentinel` pattern for `pullError`; `props` includes `pullFailed`, `pullError`, and `lastPulledAt`.

- [ ] **Step 5: Run push and pull concurrently in `SyncBloc`, emitting after push**

`SyncBloc` now takes `SyncPushUseCase` and `SyncPullUseCase` instead of `SyncAllUseCase` for `SyncRequested` (master sync keeps its own path). The two futures start together so pull is not blocked by push, but the bloc emits as soon as push finishes:

```dart
Future<void> _runSyncRequested(Emitter<SyncState> emit) async {
  emit(state.copyWith(status: SyncStatus.inProgress, message: null));

  final pushFuture = _syncPushUseCase();
  // Keep pull running in the background but never leave its error unhandled.
  SyncResult? pullResult;
  Object? pullFailure;
  final pullFuture = _syncPullUseCase().then<SyncResult>((result) {
    pullResult = result;
    return result;
  }).catchError((Object error) {
    pullFailure = error;
    return const SyncResult();
  });

  final pushResult = await pushFuture;
  final pendingCount = await _getPendingCount();

  // Intermediate: push backlog is accurate while a slow pull is still going.
  emit(state.copyWith(
    status: pushResult.rejected > 0
        ? SyncStatus.needsReview
        : pushResult.retryable > 0
            ? SyncStatus.error
            : SyncStatus.inProgress,
    pendingCount: pendingCount,
    result: pushResult,
    lastSyncedAt: DateTime.now().toUtc(),
    message: pushResult.rejected > 0
        ? 'Ada event yang ditolak perlu ditinjau.'
        : pushResult.retryable > 0
            ? 'Sebagian event belum tersinkron dan akan dicoba lagi.'
            : null,
  ));

  await pullFuture;
  final pull = pullFailure != null
      ? SyncResult(pullFailed: true, pullError: friendlyErrorMessage(pullFailure!))
      : pullResult ?? const SyncResult();
  final merged = mergeSyncResults(pushResult, pull);

  emit(state.copyWith(
    status: merged.rejected > 0
        ? SyncStatus.needsReview
        : (merged.retryable > 0 || merged.pullFailed)
            ? SyncStatus.error
            : SyncStatus.success,
    pendingCount: pendingCount,
    result: merged,
    pullFailed: merged.pullFailed,
    pullError: merged.pullError,
    lastPulledAt: merged.pullFailed ? state.lastPulledAt : DateTime.now().toUtc(),
    message: merged.rejected > 0
        ? 'Ada event yang ditolak perlu ditinjau.'
        : merged.pullFailed
            ? 'Data belum diperbarui. ${merged.pullError ?? 'Periksa koneksi lalu coba lagi.'}'
            : merged.retryable > 0
                ? 'Sebagian event belum tersinkron dan akan dicoba lagi.'
                : null,
  ));
}
```

Add the `SyncConnectivityChanged(bool connected)` handler:

```dart
void _onSyncConnectivityChanged(SyncConnectivityChanged event, Emitter<SyncState> emit) {
  if (!event.connected) {
    emit(state.copyWith(status: SyncStatus.offline, message: 'Tidak ada koneksi internet.'));
  } else if (state.status == SyncStatus.offline) {
    emit(state.copyWith(status: SyncStatus.idle, message: null));
  }
}
```

The catch branch of `_runSyncRequested` sets `pullFailed: true` and `pullError: friendlyErrorMessage(e)` only when the error came from pull; push errors keep their existing message.

- [ ] **Step 6: Map disconnect to `SyncStatus.offline`**

In `ConnectivitySyncBinder`, add `final void Function(bool connected)? onConnectionChanged;` and call it on every connectivity change (including the first). In `app.dart`:

```dart
_connectivitySyncBinder = ConnectivitySyncBinder(
  connectedStream: /* unchanged */,
  requestSync: _requestSyncNow,
  onConnectionChanged: (connected) =>
      _syncBloc.add(SyncConnectivityChanged(connected)),
);
```

Add a binder test: `connectedStream` emits `false` then `true` → `onConnectionChanged` receives `[false, true]`.

- [ ] **Step 7: Update the banner**

Copy contract:
- Early return must include `pullFailed`: `if (!needsAttention && pending == 0 && !pullFailed) return SizedBox.shrink();`, and `needsAttention` includes `pullFailed`.
- `pendingCount > 0` → title `'$pendingCount data belum terkirim'`.
- else `pullFailed` → title `'Data server tertunda'`.
- else offline/needs-attention copy as today.
- Subtitle when `pullFailed`: `'Pembaruan server tertunda: ${pullError ?? 'akan dicoba lagi otomatis'}'`.
- Subtitle when only pending: `'Tersimpan di perangkat dan dikirim otomatis saat online.'`.
- If both are true, the title is the push backlog and the subtitle includes the pull message (both facts visible).

- [ ] **Step 8: Update the status icon**

- `pendingCount > 0` → `Icons.cloud_upload` (grey).
- `pullFailed && pendingCount == 0` → `Icons.cloud_off` (orange) with tooltip `pullError`.
- existing inProgress/needsReview cases keep priority; `SyncStatus.offline` keeps its grey cloud icon.

- [ ] **Step 9: Run tests**

Run: `cd apps/mobile && flutter test && flutter analyze`
Expected: all tests pass and no analyzer issues.

---

### Task 5: End-to-end verification

- [ ] Run `cd apps/mobile && flutter test` → all tests pass.
- [ ] Run `cd apps/mobile && flutter analyze` → no issues.
- [ ] Build the APK: `flutter build apk --debug --dart-define=SECPAT_API_BASE_URL=https://secpat.widify.cyou` → built.
- [ ] If a device is connected (`adb devices`), install with `adb install -r build/app/outputs/flutter-apk/app-debug.apk`.
- [ ] Manual smoke: log in as `guard01`, scan two checkpoints back-to-back and confirm one `/sync/push` request carries both; background the app with a pending outbox entry and confirm a one-off WorkManager run is registered (`adb shell dumpsys jobscheduler | grep secpat`).
- [ ] Record results in `.superpowers/sdd/2026-12-11-sync-latency-quick-wins/progress.md`.

## Self-Review

- **Spec coverage:** adaptive debounce → Task 1; WAL/busy timeout → Task 2; split push/pull → Task 3; one-off background sync → Task 3b; separate status UI → Task 4; verification → Task 5.
- **Step scan:** every test step names exact assertions; every code step names the exact signature and file. No "handle edge cases" placeholders.
- **Type consistency:** `SyncUrgency`, `syncBatchDebounce`, `urgencyForDutyState`, `urgencyForPatrolState(state, previous:)`, `applySqlitePragmas`, `syncPush`, `syncPull`, `mergeSyncResults`, `_pullRequestedAgain`, `syncOneOffTaskName`, `registerOneTimeSync`, `shouldScheduleBackgroundSync`, `hasPendingWork`, `SyncConnectivityChanged`, `onConnectionChanged`, `pullFailed`, `pullError`, `lastPulledAt`, and `RecordFaceVerificationUseCase(onRecorded:)` are defined once and reused with the same names.
- **Review Focus mapping:** deferred-sync-once (Task 1 tests + timer replace semantics), push-not-masking-pull (Task 3 and Task 4 tests), no double processing (Task 3 single-flight test), key-before-WAL (Task 2 setup order), background scheduling guards (Task 3b policy tests), banner shows both facts (Task 4 widget test).
- **Proportion:** tasks describe interfaces, test contracts, and the few algorithms that are not obvious; the implementer writes the bodies.
