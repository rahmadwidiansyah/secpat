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
    final asset = await getMediaAsset(mediaAssetId);
    if (asset == null) return 0;
    final path = asset.filePath;

    final samePathAssets = await (_db.select(_db.mediaAssets)
          ..where((t) => t.filePath.equals(path)))
        .get();
    final assetIds = samePathAssets.map((row) => row.id).toList(growable: false);

    var count = assetIds.where((id) => id != mediaAssetId).length;

    final eventRefs = await (_db.select(_db.patrolEvents)
          ..where((t) => t.photoPath.equals(path) | t.selfiePath.equals(path)))
        .get();
    count += eventRefs.length;

    if (assetIds.isNotEmpty) {
      final uploadRefs = await (_db.select(_db.outboxUploads)
            ..where((t) => t.mediaAssetId.isIn(assetIds)))
          .get();
      count += uploadRefs.length;
    }

    final outboxRows = await _db.select(_db.outbox).get();
    for (final row in outboxRows) {
      if (row.payloadJson.contains(path) ||
          assetIds.any((id) => row.payloadJson.contains(id))) {
        count++;
      }
    }

    return count;
  }

  /// Deletes only the physical file. The media row is kept as metadata until
  /// retention explicitly removes it.
  Future<bool> deleteMediaFileIfUnreferenced(String mediaAssetId) {
    return _db.transaction(() async {
      if (await mediaReferenceCount(mediaAssetId) > 0) return false;
      final asset = await getMediaAsset(mediaAssetId);
      if (asset == null) return false;
      final file = File(asset.filePath);
      if (await file.exists()) await file.delete();
      return true;
    });
  }
}