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
          // created_at is stored at second precision; id (UUIDv7) preserves the
          // original insertion order for events created in the same second.
          ..orderBy([
            (t) => OrderingTerm.asc(t.createdAt),
            (t) => OrderingTerm.asc(t.id),
          ])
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

  Future<void> markOutboxRejected(
    String id,
    String error, {
    String? errorCode,
  }) async {
    final entry = await getOutboxEntry(id);
    await (_db.update(_db.outbox)..where((t) => t.id.equals(id))).write(
      OutboxCompanion(
        status: const Value('rejected'),
        lastError: Value(error),
        errorCode: Value(errorCode),
        attempts: Value((entry?.attempts ?? 0) + 1),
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

  Future<List<OutboxData>> getRejectedOutbox() {
    return (_db.select(_db.outbox)
          ..where((t) => t.status.equals('rejected')))
        .get();
  }

  Future<void> archiveOutbox(String id, String reason) async {
    await (_db.update(_db.outbox)..where((t) => t.id.equals(id))).write(
      OutboxCompanion(
        archivedAt: Value(DateTime.now().toUtc()),
        archiveReason: Value(reason),
      ),
    );
  }

  Future<List<OutboxData>> getArchivedOutbox() {
    return (_db.select(_db.outbox)
          ..where((t) => t.archivedAt.isNotNull()))
        .get();
  }

  /// Whether a pending entry of one of [eventTypes] mentions [fragment]
  /// (e.g. a session id) in its payload.
  Future<bool> hasPendingEventFor(
    Iterable<String> eventTypes,
    String fragment,
  ) async {
    final types = eventTypes.toList(growable: false);
    if (types.isEmpty) return false;
    final row = await (_db.select(_db.outbox)
          ..where((t) =>
              t.status.equals('pending') &
              t.eventType.isIn(types) &
              t.payloadJson.like('%$fragment%'))
          ..limit(1))
        .getSingleOrNull();
    return row != null;
  }

  /// Whether a pending entry's payload mentions [fragment] (e.g. a session id),
  /// regardless of how many entries are queued.
  Future<bool> hasPendingPayloadContaining(String fragment) async {
    final row = await (_db.select(_db.outbox)
          ..where((t) =>
              t.status.equals('pending') &
              t.payloadJson.like('%$fragment%'))
          ..limit(1))
        .getSingleOrNull();
    return row != null;
  }
}