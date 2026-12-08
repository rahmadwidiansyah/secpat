import 'package:drift/drift.dart';
import '../app_database.dart';

class QrSigningKeysDao {
  final AppDatabase _db;

  QrSigningKeysDao(this._db);

  Future<void> upsertKey(QrSigningKeysCompanion entry) {
    return _db.into(_db.qrSigningKeys).insertOnConflictUpdate(entry);
  }

  Future<QrSigningKey?> getActiveKey() {
    final now = DateTime.now().toUtc();
    return (_db.select(_db.qrSigningKeys)
          ..where((k) => k.isActive.equals(true) & k.notAfter.isBiggerThanValue(now))
          ..orderBy([(k) => OrderingTerm.desc(k.notAfter)])
          ..limit(1))
        .getSingleOrNull();
  }

  Future<QrSigningKey?> getKey(String keyId) {
    return (_db.select(_db.qrSigningKeys)
          ..where((k) => k.id.equals(keyId)))
        .getSingleOrNull();
  }

  Future<List<QrSigningKey>> getAllKeys() {
    return _db.select(_db.qrSigningKeys).get();
  }

  Future<void> deactivateKey(String keyId) {
    return (_db.update(_db.qrSigningKeys)
          ..where((k) => k.id.equals(keyId)))
        .write(const QrSigningKeysCompanion(isActive: Value(false)));
  }

  Future<void> deleteExpiredKeys() {
    final now = DateTime.now().toUtc();
    return (_db.delete(_db.qrSigningKeys)
          ..where((k) => k.notAfter.isSmallerThanValue(now)))
        .go();
  }
}