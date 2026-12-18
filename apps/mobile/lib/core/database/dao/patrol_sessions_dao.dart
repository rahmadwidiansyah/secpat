import 'package:drift/drift.dart';
import '../app_database.dart';

class PatrolSessionsDao {
  final AppDatabase _db;

  PatrolSessionsDao(this._db);

  Future<void> insertPatrolSession(PatrolSessionsCompanion session) async {
    await _db.into(_db.patrolSessions).insert(session);
  }

  Future<PatrolSession?> getPatrolSession(String id) async {
    return (_db.select(_db.patrolSessions)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  /// Number of runs already recorded for one route inside a duty session,
  /// regardless of status. The next run is this plus one.
  Future<int> countPatrolSessionsForDutyRoute(
    String dutySessionId,
    String routeId,
  ) async {
    final count = _db.patrolSessions.id.count();
    final query = _db.selectOnly(_db.patrolSessions)
      ..addColumns([count])
      ..where(_db.patrolSessions.dutySessionId.equals(dutySessionId) &
          _db.patrolSessions.routeId.equals(routeId));
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }

  Future<PatrolSession?> getActivePatrolSession(String guardUserId) async {
    return (_db.select(_db.patrolSessions)
          ..where((t) => t.guardUserId.equals(guardUserId) & t.status.equals('active'))
          ..orderBy([(t) => OrderingTerm.desc(t.startedAtDevice)])
          ..limit(1))
        .getSingleOrNull();
  }

  Future<PatrolSession?> getActivePatrolSessionForDuty(String dutySessionId) async {
    return (_db.select(_db.patrolSessions)
          ..where((t) => t.dutySessionId.equals(dutySessionId) & t.status.equals('active'))
          ..orderBy([(t) => OrderingTerm.desc(t.startedAtDevice)])
          ..limit(1))
        .getSingleOrNull();
  }

  Stream<PatrolSession?> watchActivePatrolSession(String guardUserId) {
    return (_db.select(_db.patrolSessions)
          ..where((t) => t.guardUserId.equals(guardUserId) & t.status.equals('active'))
          ..orderBy([(t) => OrderingTerm.desc(t.startedAtDevice)])
          ..limit(1))
        .watchSingleOrNull();
  }

  Future<void> updatePatrolSession(PatrolSessionsCompanion session) async {
    await _db.update(_db.patrolSessions).replace(session);
  }

  Future<int> completeActivePatrolSessionsForDuty(
    String dutySessionId,
    DateTime completedTime,
  ) async {
    return (_db.update(_db.patrolSessions)
          ..where((t) =>
              t.dutySessionId.equals(dutySessionId) & t.status.equals('active')))
        .write(PatrolSessionsCompanion(
      completedAtDevice: Value(completedTime),
      status: const Value('completed'),
    ));
  }

  Future<void> completePatrolSession(String id, DateTime completedTime) async {
    await (_db.update(_db.patrolSessions)..where((t) => t.id.equals(id))).write(
      PatrolSessionsCompanion(
        completedAtDevice: Value(completedTime),
        status: const Value('completed'),
      ),
    );
  }

  Future<void> incrementRunNumber(String id) async {
    final session = await getPatrolSession(id);
    if (session != null) {
      await (_db.update(_db.patrolSessions)..where((t) => t.id.equals(id))).write(
        PatrolSessionsCompanion(runNumber: Value(session.runNumber + 1)),
      );
    }
  }

  Future<List<PatrolSession>> getUnsyncedPatrolSessions() async {
    return (_db.select(_db.patrolSessions)
          ..where((t) => t.syncedAt.isNull() & t.status.equals('completed')))
        .get();
  }

  Future<void> markSynced(String id, DateTime syncedAt) async {
    await (_db.update(_db.patrolSessions)..where((t) => t.id.equals(id))).write(
      PatrolSessionsCompanion(syncedAt: Value(syncedAt)),
    );
  }

  Future<List<PatrolSession>> getPatrolSessionsForGuardSince(
    String guardUserId,
    DateTime from,
  ) async {
    return (_db.select(_db.patrolSessions)
          ..where((t) =>
              t.guardUserId.equals(guardUserId) &
              t.startedAtDevice.isBiggerOrEqualValue(from))
          ..orderBy([(t) => OrderingTerm.asc(t.startedAtDevice)]))
        .get();
  }

  /// Completed rounds for [guardUserId], watched so the task labels update as
  /// soon as a round is finished.
  Stream<List<PatrolSession>> watchCompletedPatrolSessionsForGuard(
    String guardUserId,
  ) {
    return (_db.select(_db.patrolSessions)
          ..where((t) =>
              t.guardUserId.equals(guardUserId) & t.status.equals('completed')))
        .watch();
  }

  /// Every local run for [guardUserId], active or completed, so the task cards
  /// can show per-route progress and which route is running.
  Stream<List<PatrolSession>> watchPatrolSessionsForDuty(
    String dutySessionId,
  ) {
    return (_db.select(_db.patrolSessions)
          ..where((t) => t.dutySessionId.equals(dutySessionId))
          ..orderBy([(t) => OrderingTerm.asc(t.startedAtDevice)]))
        .watch();
  }

  Stream<List<PatrolSession>> watchPatrolSessionsForGuard(
    String guardUserId,
  ) {
    return (_db.select(_db.patrolSessions)
          ..where((t) => t.guardUserId.equals(guardUserId)))
        .watch();
  }
}