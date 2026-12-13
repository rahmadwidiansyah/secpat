import 'dart:convert';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/features/sync/data/repositories/sync_repository_impl.dart';

import 'sync_test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late AppDatabase db;
  late FakeSyncRemote remote;
  late SyncRepositoryImpl repository;

  Future<void> seedOutbox(
    String id,
    String eventType,
    Map<String, dynamic> payload,
  ) async {
    await db.outboxDao.insertOutbox(OutboxCompanion.insert(
      id: id,
      eventType: eventType,
      payloadJson: jsonEncode(payload),
      idempotencyKey: 'idem-$id',
      status: const Value('pending'),
      attempts: const Value(0),
      createdAt: DateTime.now().toUtc(),
    ));
  }

  setUp(() async {
    db = AppDatabase.forTesting();
    remote = FakeSyncRemote();
    repository = SyncRepositoryImpl(
      outboxDao: db.outboxDao,
      syncStateDao: db.syncStateDao,
      remoteDataSource: remote,
      deviceIdProvider: () async => 'device-1',
    );
    await db.syncStateDao.setSyncState(
      'patrol_id_map',
      jsonEncode({'ps-1': 'server-ps-1'}),
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('dua checkpoint offline dikirim dalam satu request push', () async {
    await seedOutbox('ob-1', 'patrol.checkpoint', {
      'patrol_session_id': 'ps-1',
      'checkpoint_id': 'cp-1',
      'patrol_event_id': 'local-e1',
      'scanned_at': DateTime.utc(2026, 12, 11, 10).toIso8601String(),
    });
    await seedOutbox('ob-2', 'patrol.checkpoint', {
      'patrol_session_id': 'ps-1',
      'checkpoint_id': 'cp-2',
      'patrol_event_id': 'local-e2',
      'scanned_at': DateTime.utc(2026, 12, 11, 10, 5).toIso8601String(),
    });

    await repository.syncAll();

    expect(remote.pushCount, 1);
    expect(remote.pushCalls.single, hasLength(2));
    expect(
      remote.pushCalls.single.map((event) => event['event_id']).toSet(),
      {'idem-ob-1', 'idem-ob-2'},
    );
    expect((await db.outboxDao.getOutboxEntry('ob-1'))!.status, 'synced');
    expect((await db.outboxDao.getOutboxEntry('ob-2'))!.status, 'synced');

    final map = jsonDecode(
      (await db.syncStateDao.getSyncState('patrol_event_id_map'))!,
    ) as Map;
    expect(map['local-e1'], 'server-idem-ob-1');
  });

  test('checkpoint menunggu start yang ditolak -> DEPENDENCY_REJECTED',
      () async {
    remote.patrolStartError = 'SERVER_REJECTED';
    await seedOutbox('ob-start', 'patrol.start', {
      'patrol_session_id': 'ps-2',
      'duty_session_id': 'ds-1',
      'route_id': 'route-1',
    });
    await seedOutbox('ob-cp', 'patrol.checkpoint', {
      'patrol_session_id': 'ps-2',
      'checkpoint_id': 'cp-1',
      'patrol_event_id': 'local-e1',
      'scanned_at': DateTime.utc(2026, 12, 11, 10).toIso8601String(),
    });
    await db.syncStateDao.setSyncState(
      'duty_id_map',
      jsonEncode({'ds-1': 'server-ds-1'}),
    );

    await repository.syncAll();
    await db.outboxDao.markOutboxRejected('ob-start', 'REJECTED');
    await repository.clearRetrySchedule();

    // Outbox start sudah rejected sebelum run berikutnya.
    await repository.syncAll();

    expect((await db.outboxDao.getOutboxEntry('ob-cp'))!.status, 'rejected');
    expect(
      (await db.outboxDao.getOutboxEntry('ob-cp'))!.lastError,
      'DEPENDENCY_REJECTED',
    );
  });
}
