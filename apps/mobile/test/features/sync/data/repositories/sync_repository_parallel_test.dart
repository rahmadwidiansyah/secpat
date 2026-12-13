import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/features/sync/data/repositories/sync_pull_coordinator.dart';
import 'package:secpat_mobile/features/sync/data/repositories/sync_pull_processor.dart';
import 'package:secpat_mobile/features/sync/data/repositories/sync_repository_impl.dart';
import 'package:secpat_mobile/features/sync/domain/repositories/sync_repository.dart';

import 'sync_test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late AppDatabase db;
  late FakeSyncRemote remote;
  late SyncRepositoryImpl repository;

  setUp(() async {
    db = AppDatabase.forTesting();
    remote = FakeSyncRemote();
    repository = SyncRepositoryImpl(
      outboxDao: db.outboxDao,
      syncStateDao: db.syncStateDao,
      remoteDataSource: remote,
      deviceIdProvider: () async => 'device-1',
      pullCoordinator: SyncPullCoordinator(
        remoteDataSource: remote,
        syncStateDao: db.syncStateDao,
        processor: SyncPullProcessor(db),
      ),
    );
    await db.syncStateDao.setSyncState(
      'patrol_id_map',
      jsonEncode({'ps-1': 'server-ps-1'}),
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('pull selesai walau push masih menunggu respons', () async {
    remote.pushGate = Completer<void>();
    await seedCheckpointOutbox(db, 'ob-1');

    final sync = repository.syncAll();
    await remote.pullStarted.future.timeout(const Duration(seconds: 3));
    expect(remote.pullCalls, 1);

    remote.pushGate!.complete();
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
    final result = await first;
    // The follow-up cycle has nothing left to send; it must not erase the
    // counts of the cycle that actually synced the event.
    expect(result.synced, 1);
  });

  test('permintaan pull saat pull berjalan dijalankan sekali lagi', () async {
    remote.pullGate = Completer<void>();
    final first = repository.syncPull();
    await remote.pullStarted.future;
    expect(remote.pullCalls, 1);

    final second = await repository.syncPull();
    expect(second.alreadyRunning, isTrue);

    remote.pullGate!.complete();
    await first;
    expect(remote.pullCalls, 2);
  });

  test('merge mempertahankan alreadyRunning dari salah satu sisi', () {
    final merged = mergeSyncResults(
      const SyncResult(alreadyRunning: true),
      const SyncResult(),
    );

    expect(merged.alreadyRunning, isTrue);
  });
}
