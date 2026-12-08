import '../app_database.dart';

class MediaAssetsDao {
  final AppDatabase _db;

  MediaAssetsDao(this._db);

  Future<void> insertMediaAsset(MediaAssetsCompanion asset) async {
    await _db.into(_db.mediaAssets).insert(asset);
  }

  Future<MediaAsset?> getMediaAsset(String id) async {
    return (_db.select(_db.mediaAssets)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<MediaAsset>> getMediaAssetsByPatrolEvent(String patrolEventId) async {
    return (_db.select(_db.mediaAssets)
          ..where((t) => t.patrolEventId.equals(patrolEventId)))
        .get();
  }

  Future<List<MediaAsset>> getMediaAssetsByIncident(String incidentId) async {
    return (_db.select(_db.mediaAssets)
          ..where((t) => t.incidentId.equals(incidentId)))
        .get();
  }
}