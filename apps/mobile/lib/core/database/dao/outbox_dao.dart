import 'package:drift/drift.dart';
import '../app_database.dart';

class OutboxDao {
  final AppDatabase _db;

  OutboxDao(this._db);

  Future<void> insertOutbox(OutboxCompanion entry) async {
    await _db.into(_db.outbox).insert(entry);
  }

  Future<OutboxData?> getOutboxEntry(String id) async {
    return (_db.select(_db.outbox)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<OutboxData?> getOutboxEntryByIdempotencyKey(String idempotencyKey) async {
    return (_db.select(_db.outbox)
          ..where((t) => t.idempotencyKey.equals(idempotencyKey)))
        .getSingleOrNull();
  }

  Future<List<OutboxData>> getPendingOutbox({int limit = 50}) async {
    return (_db.select(_db.outbox)
          ..where((t) => t.status.equals('pending'))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)])
          ..limit(limit))
        .get();
  }

  Future<void> markOutboxSynced(String id, DateTime sentAt) async {
    await (_db.update(_db.outbox)..where((t) => t.id.equals(id))).write(
      OutboxCompanion(
        status: const Value('synced'),
        sentAt: Value(sentAt),
        lastError: const Value(null),
      ),
    );
  }

  Future<void> markOutboxRejected(String id, String error) async {
    await (_db.update(_db.outbox)..where((t) => t.id.equals(id))).write(
      OutboxCompanion(
        status: const Value('rejected'),
        lastError: Value(error),
      ),
    );
  }

  Future<void> incrementAttempts(String id, String error) async {
    final entry = await getOutboxEntry(id);
    if (entry != null) {
      await (_db.update(_db.outbox)..where((t) => t.id.equals(id))).write(
        OutboxCompanion(
          attempts: Value(entry.attempts + 1),
          lastError: Value(error),
        ),
      );
    }
  }

  Future<int> getPendingCount() async {
    final query = _db.selectOnly(_db.outbox)
      ..addColumns([_db.outbox.id.count()])
      ..where(_db.outbox.status.equals('pending'));
    final result = await query.getSingle();
    return result.read(_db.outbox.id.count()) ?? 0;
  }
}