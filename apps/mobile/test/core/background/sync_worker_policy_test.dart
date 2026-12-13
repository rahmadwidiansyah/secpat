import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/background/sync_worker.dart';
import 'package:secpat_mobile/core/database/app_database.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test('jadwalkan saat login dan ada outbox tertunda', () {
    expect(
      shouldScheduleBackgroundSync(authenticated: true, pendingCount: 2),
      isTrue,
    );
  });

  test('tidak jadwalkan saat logout atau outbox kosong', () {
    expect(
      shouldScheduleBackgroundSync(authenticated: false, pendingCount: 2),
      isFalse,
    );
    expect(
      shouldScheduleBackgroundSync(authenticated: true, pendingCount: 0),
      isFalse,
    );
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
