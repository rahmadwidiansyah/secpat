import 'package:drift/drift.dart';
import '../app_database.dart';

class CheckpointQrCodesDao {
  final AppDatabase _db;

  CheckpointQrCodesDao(this._db);

  Future<void> upsertQrCode(CheckpointQrCodesCompanion entry) {
    return _db.into(_db.checkpointQrCodes).insertOnConflictUpdate(entry);
  }

  Future<CheckpointQrCode?> getQrCode(String checkpointId, String keyId, int version) {
    return (_db.select(_db.checkpointQrCodes)
          ..where((q) =>
              q.checkpointId.equals(checkpointId) &
              q.keyId.equals(keyId) &
              q.version.equals(version)))
        .getSingleOrNull();
  }

  Future<CheckpointQrCode?> getLatestQrCodeForCheckpoint(String checkpointId) {
    return (_db.select(_db.checkpointQrCodes)
          ..where((q) => q.checkpointId.equals(checkpointId))
          ..orderBy([(q) => OrderingTerm.desc(q.version)])
          ..limit(1))
        .getSingleOrNull();
  }

  Future<List<CheckpointQrCode>> getQrCodesForCheckpoint(String checkpointId) {
    return (_db.select(_db.checkpointQrCodes)
          ..where((q) => q.checkpointId.equals(checkpointId))
          ..orderBy([(q) => OrderingTerm.desc(q.version)]))
        .get();
  }

  Future<List<CheckpointQrCode>> getValidQrCodesForCheckpoint(String checkpointId) {
    final now = DateTime.now().toUtc();
    return (_db.select(_db.checkpointQrCodes)
          ..where((q) =>
              q.checkpointId.equals(checkpointId) &
              q.notAfter.isBiggerThanValue(now)))
        .get();
  }

  Future<void> deleteExpiredQrCodes() {
    final now = DateTime.now().toUtc();
    return (_db.delete(_db.checkpointQrCodes)
          ..where((q) => q.notAfter.isSmallerThanValue(now)))
        .go();
  }
}