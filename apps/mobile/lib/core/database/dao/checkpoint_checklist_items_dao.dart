import 'package:drift/drift.dart';
import '../app_database.dart';

class CheckpointChecklistItemsDao {
  final AppDatabase _db;

  CheckpointChecklistItemsDao(this._db);

  Future<List<CheckpointChecklistItem>> getForCheckpoint(String checkpointId) {
    return (_db.select(_db.checkpointChecklistItems)
          ..where((table) =>
              table.checkpointId.equals(checkpointId) & table.isActive.equals(true))
          ..orderBy([(table) => OrderingTerm.asc(table.sortOrder)]))
        .get();
  }

  /// Bootstrap is authoritative for a checkpoint, so replace its whole set.
  Future<void> replaceForCheckpoint(
    String checkpointId,
    List<CheckpointChecklistItemsCompanion> items,
  ) async {
    await (_db.delete(_db.checkpointChecklistItems)
          ..where((table) => table.checkpointId.equals(checkpointId)))
        .go();
    await _db.batch((batch) {
      batch.insertAll(_db.checkpointChecklistItems, items);
    });
  }
}
