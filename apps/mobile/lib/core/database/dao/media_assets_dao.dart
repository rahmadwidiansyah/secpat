import 'dart:io';

import 'package:drift/drift.dart';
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

  Future<int> mediaReferenceCount(String mediaAssetId) async {
    final query = _db.selectOnly(_db.outboxUploads)
      ..addColumns([_db.outboxUploads.id.count()])
      ..where(_db.outboxUploads.mediaAssetId.equals(mediaAssetId));
    final row = await query.getSingle();
    return row.read(_db.outboxUploads.id.count()) ?? 0;
  }

  /// Deletes only the physical file. The media row is kept as metadata until
  /// retention explicitly removes it.
  Future<bool> deleteMediaFileIfUnreferenced(String mediaAssetId) async {
    if (await mediaReferenceCount(mediaAssetId) > 0) return false;
    final asset = await getMediaAsset(mediaAssetId);
    if (asset == null) return false;
    final file = File(asset.filePath);
    if (await file.exists()) await file.delete();
    return true;
  }
}