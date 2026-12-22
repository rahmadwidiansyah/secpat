import 'package:drift/drift.dart';
import '../app_database.dart';

class PatrolFindingsDao {
  final AppDatabase _db;

  PatrolFindingsDao(this._db);

  Future<void> insertFinding(PatrolFindingsCompanion finding) async {
    await _db.into(_db.patrolFindings).insert(finding);
  }

  Future<PatrolFinding?> getFinding(String id) async {
    return (_db.select(_db.patrolFindings)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<List<PatrolFinding>> getFindingsBySession(
    String patrolSessionId,
  ) async {
    return (_db.select(_db.patrolFindings)
          ..where((t) => t.patrolSessionId.equals(patrolSessionId))
          ..orderBy([(t) => OrderingTerm.asc(t.occurredAtDevice)]))
        .get();
  }

  Future<void> markSynced(
    String id, {
    required String serverFindingId,
  }) async {
    await (_db.update(_db.patrolFindings)..where((t) => t.id.equals(id))).write(
      PatrolFindingsCompanion(
        serverFindingId: Value(serverFindingId),
        syncStatus: const Value('synced'),
      ),
    );
  }

  Future<void> markRejected(String id, String error) async {
    await (_db.update(_db.patrolFindings)..where((t) => t.id.equals(id))).write(
      PatrolFindingsCompanion(
        syncStatus: const Value('rejected'),
        syncError: Value(error),
      ),
    );
  }

  /// Applies a server-side finding change (id, handling, resolution) to the
  /// local history row identified by the client finding UUID.
  Future<void> applyServerChange({
    required String clientFindingId,
    required String serverFindingId,
    String? handlingStatus,
    String? resolutionNote,
    DateTime? resolvedAt,
  }) async {
    await (_db.update(_db.patrolFindings)
          ..where((t) => t.id.equals(clientFindingId)))
        .write(PatrolFindingsCompanion(
      serverFindingId: Value(serverFindingId),
      syncStatus: const Value('synced'),
      syncError: const Value(null),
      handlingStatus: handlingStatus == null
          ? const Value.absent()
          : Value(handlingStatus),
      resolutionNote: resolutionNote == null
          ? const Value.absent()
          : Value(resolutionNote),
      resolvedAt:
          resolvedAt == null ? const Value.absent() : Value(resolvedAt),
    ));
  }

  /// Marks checklist findings carried in an accepted checklist event as
  /// synced. Their server ids are resolved later by pull.
  Future<void> markSyncedByIds(Iterable<String> ids) async {
    final list = ids.toList(growable: false);
    if (list.isEmpty) return;
    await (_db.update(_db.patrolFindings)
          ..where((t) => t.id.isIn(list)))
        .write(const PatrolFindingsCompanion(syncStatus: Value('synced')));
  }
}
