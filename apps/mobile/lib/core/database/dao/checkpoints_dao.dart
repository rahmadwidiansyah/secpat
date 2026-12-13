import 'package:drift/drift.dart';
import '../app_database.dart';

class CheckpointsDao {
  final AppDatabase _db;

  CheckpointsDao(this._db);

  Future<void> insertCheckpoint(CheckpointsCompanion checkpoint) async {
    await _db.into(_db.checkpoints).insertOnConflictUpdate(checkpoint);
  }

  Future<Checkpoint?> getCheckpoint(String id) async {
    return (_db.select(_db.checkpoints)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<CheckpointChecklistItem>> getChecklistItems(String checkpointId) {
    return (_db.select(_db.checkpointChecklistItems)
          ..where((t) => t.checkpointId.equals(checkpointId) & t.isActive.equals(true))
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .get();
  }

  Future<List<Checkpoint>> getCheckpointsByZone(String zoneId) async {
    return (_db.select(_db.checkpoints)
          ..where((t) => t.zoneId.equals(zoneId) & t.isActive.equals(true))
          ..orderBy([(t) => OrderingTerm.asc(t.code)]))
        .get();
  }

  Future<List<Checkpoint>> getActiveCheckpoints() async {
    return (_db.select(_db.checkpoints)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([(t) => OrderingTerm.asc(t.code)]))
        .get();
  }

  Future<Checkpoint?> getCheckpointByCode(String code) async {
    return (_db.select(_db.checkpoints)
          ..where((t) => t.code.equals(code) & t.isActive.equals(true)))
        .getSingleOrNull();
  }

  Future<void> updateQrKey(String checkpointId, String publicKey, int version, int validityDays, int graceDays) async {
    await (_db.update(_db.checkpoints)..where((t) => t.id.equals(checkpointId))).write(
      CheckpointsCompanion(
        qrPublicKey: Value(publicKey),
        qrKeyVersion: Value(version),
        qrValidityDays: Value(validityDays),
        qrGraceDays: Value(graceDays),
      ),
    );
  }

  Future<List<Checkpoint>> getCheckpointsByRoute(String routeId) async {
    // Join route_checkpoints with checkpoints using a custom join
    final query = _db.select(_db.checkpoints)
      ..join([
        innerJoin(
          _db.routeCheckpoints,
          _db.routeCheckpoints.checkpointId.equalsExp(_db.checkpoints.id),
        ),
      ])
      ..where((t) => _db.routeCheckpoints.routeId.equals(routeId))
      ..orderBy([(t) => OrderingTerm.asc(_db.checkpoints.code)]);
    
    return query.get();
  }

  Future<void> updateCheckpoint(CheckpointsCompanion checkpoint) async {
    await _db.update(_db.checkpoints).replace(checkpoint);
  }
}