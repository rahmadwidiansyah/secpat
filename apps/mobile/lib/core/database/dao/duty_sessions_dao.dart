import 'package:drift/drift.dart';
import '../app_database.dart';

class DutySessionsDao {
  final AppDatabase _db;

  DutySessionsDao(this._db);

  Future<void> insertDutySession(DutySessionsCompanion session) async {
    await _db.into(_db.dutySessions).insert(session);
  }

  Future<DutySession?> getDutySession(String id) async {
    return (_db.select(_db.dutySessions)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<DutySession?> getActiveDutySession(String guardUserId) async {
    return (_db.select(_db.dutySessions)
          ..where((t) => t.guardUserId.equals(guardUserId) & t.status.equals('active'))
          ..orderBy([(t) => OrderingTerm.desc(t.checkInDeviceAt)])
          ..limit(1))
        .getSingleOrNull();
  }

  Stream<DutySession?> watchActiveDutySession(String guardUserId) {
    return (_db.select(_db.dutySessions)
          ..where((t) => t.guardUserId.equals(guardUserId) & t.status.equals('active'))
          ..orderBy([(t) => OrderingTerm.desc(t.checkInDeviceAt)])
          ..limit(1))
        .watchSingleOrNull();
  }

  Future<List<DutySession>> getDutySessionsByAssignment(String assignmentId) async {
    return (_db.select(_db.dutySessions)
          ..where((t) => t.assignmentId.equals(assignmentId)))
        .get();
  }

  Future<void> updateDutySession(DutySessionsCompanion session) async {
    await _db.update(_db.dutySessions).replace(session);
  }

  Future<void> checkOutDutySession(String id, DateTime checkOutTime) async {
    await (_db.update(_db.dutySessions)..where((t) => t.id.equals(id))).write(
      DutySessionsCompanion(
        checkOutDeviceAt: Value(checkOutTime),
        status: const Value('completed'),
      ),
    );
  }

  Future<List<DutySession>> getUnsyncedDutySessions() async {
    return (_db.select(_db.dutySessions)
          ..where((t) => t.syncedAt.isNull() & t.status.equals('completed')))
        .get();
  }

  Future<void> markSynced(String id, DateTime syncedAt) async {
    await (_db.update(_db.dutySessions)..where((t) => t.id.equals(id))).write(
      DutySessionsCompanion(syncedAt: Value(syncedAt)),
    );
  }

  Future<void> markServerConfirmed(String id, DateTime serverAt) async {
    await (_db.update(_db.dutySessions)..where((t) => t.id.equals(id))).write(
      DutySessionsCompanion(
        status: const Value('active'),
        checkInServerAt: Value(serverAt),
      ),
    );
  }

  Future<void> markRejected(String id) async {
    await (_db.update(_db.dutySessions)..where((t) => t.id.equals(id))).write(
      DutySessionsCompanion(
        status: const Value('rejected'),
        syncedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }
}