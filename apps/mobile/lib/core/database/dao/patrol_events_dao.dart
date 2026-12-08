import 'package:drift/drift.dart';
import '../app_database.dart';

class PatrolEventsDao {
  final AppDatabase _db;

  PatrolEventsDao(this._db);

  Future<void> insertPatrolEvent(PatrolEventsCompanion event) async {
    await _db.into(_db.patrolEvents).insert(event);
  }

  Future<PatrolEvent?> getPatrolEvent(String id) async {
    return (_db.select(_db.patrolEvents)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<PatrolEvent?> getPatrolEventByIdempotencyKey(String idempotencyKey) async {
    return (_db.select(_db.patrolEvents)
          ..where((t) => t.idempotencyKey.equals(idempotencyKey)))
        .getSingleOrNull();
  }

  Future<List<PatrolEvent>> getPatrolEventsBySession(String patrolSessionId) async {
    return (_db.select(_db.patrolEvents)
          ..where((t) => t.patrolSessionId.equals(patrolSessionId))
          ..orderBy([(t) => OrderingTerm.asc(t.sequenceOrder)]))
        .get();
  }

  Future<List<PatrolEvent>> getUnsyncedPatrolEvents() async {
    return (_db.select(_db.patrolEvents)
          ..where((t) => t.syncedAt.isNull()))
        .get();
  }

  Future<void> markSynced(String id, DateTime syncedAt) async {
    await (_db.update(_db.patrolEvents)..where((t) => t.id.equals(id))).write(
      PatrolEventsCompanion(
        syncedAt: Value(syncedAt),
        occurredAtServer: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<int> getVisitedRequiredCount(String patrolSessionId) async {
    final query = _db.selectOnly(_db.patrolEvents)
      ..addColumns([_db.patrolEvents.id.count()])
      ..where(_db.patrolEvents.patrolSessionId.equals(patrolSessionId) &
          _db.patrolEvents.eventType.equals('checkpoint'));
    final result = await query.getSingle();
    return result.read(_db.patrolEvents.id.count()) ?? 0;
  }
}