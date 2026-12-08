import 'package:drift/drift.dart';
import '../app_database.dart';

class SyncStateDao {
  final AppDatabase _db;

  SyncStateDao(this._db);

  Future<void> setSyncState(String key, String valueJson) async {
    await _db.into(_db.syncState).insertOnConflictUpdate(
      SyncStateCompanion(
        key: Value(key),
        valueJson: Value(valueJson),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<String?> getSyncState(String key) async {
    final state = await (_db.select(_db.syncState)..where((t) => t.key.equals(key))).getSingleOrNull();
    return state?.valueJson;
  }

  Future<void> deleteSyncState(String key) async {
    await (_db.delete(_db.syncState)..where((t) => t.key.equals(key))).go();
  }
}