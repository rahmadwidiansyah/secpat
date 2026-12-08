import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/features/sync/data/datasources/sync_remote_datasource.dart';

class MediaUploadCoordinator {
  final AppDatabase _db;
  final SyncRemoteDataSource _remoteDataSource;

  MediaUploadCoordinator({
    required AppDatabase db,
    required SyncRemoteDataSource remoteDataSource,
  })  : _db = db,
        _remoteDataSource = remoteDataSource;

  /// Proses semua upload pending (dipakai sinkron generik di [syncAll]).
  Future<int> processPendingUploads({int limit = 10}) async {
    final pending = await _db.outboxUploadsDao.getPendingUploads(limit: limit);
    int processed = 0;
    for (final upload in pending) {
      await _processSingleUpload(upload);
      processed++;
    }
    return processed;
  }

  /// Proses hanya upload yang terikat pada satu entri outbox (untuk
  /// insiden: foto harus terunggah sebelum create dikirim).
  Future<void> processUploadsForOutbox(String outboxId, {int limit = 20}) async {
    final uploads =
        (await _db.outboxUploadsDao.getUploadsForOutbox(outboxId))
            .where((u) => u.status == 'pending')
            .take(limit)
            .toList();
    for (final upload in uploads) {
      await _processSingleUpload(upload);
    }
  }

  /// Semua upload (status apa pun) untuk satu entri outbox.
  Future<List<OutboxUpload>> uploadsForOutbox(String outboxId) async {
    return _db.outboxUploadsDao.getUploadsForOutbox(outboxId);
  }

  Future<void> _processSingleUpload(OutboxUpload upload) async {
    final mediaAsset = await _db.mediaAssetsDao.getMediaAsset(upload.mediaAssetId);
    if (mediaAsset == null) {
      await _db.outboxUploadsDao.markFailed(upload.id, 'MEDIA_ASSET_NOT_FOUND');
      return;
    }

    final file = File(mediaAsset.filePath);
    if (!await file.exists()) {
      await _db.outboxUploadsDao.markFailed(upload.id, 'FILE_NOT_FOUND');
      return;
    }

    final bytes = await file.readAsBytes();
    if (bytes.length != mediaAsset.fileSize) {
      await _db.outboxUploadsDao.markFailed(upload.id, 'FILE_SIZE_MISMATCH');
      return;
    }

    final outboxEntry = await _db.outboxDao.getOutboxEntry(upload.outboxId);
    if (outboxEntry == null) {
      await _db.outboxUploadsDao.markFailed(upload.id, 'OUTBOX_ENTRY_NOT_FOUND');
      return;
    }

    final role = _resolveRole(outboxEntry.eventType, mediaAsset.attachmentType);

    try {
      final result = await _remoteDataSource.createMediaUpload(
        mediaId: mediaAsset.id,
        mediaRole: role,
        mimeType: 'image/jpeg',
        sizeBytes: mediaAsset.fileSize,
        sha256: mediaAsset.sha256,
      );
      if (result.mediaId.isEmpty) {
        await _db.outboxUploadsDao.markFailed(upload.id, 'UPLOAD_CREATE_FAILED');
        return;
      }
      await _db.outboxUploadsDao.markUploading(upload.id, result.mediaId);

      await _remoteDataSource.putMediaContent(
        mediaId: result.mediaId,
        mediaRole: role,
        bytes: bytes,
        sha256: mediaAsset.sha256,
      );

      final complete = await _remoteDataSource.completeMediaUpload(mediaId: result.mediaId);
      final serverMediaId = complete.serverMediaId;
      if (serverMediaId.isEmpty) {
        await _db.outboxUploadsDao.markFailed(upload.id, 'NO_SERVER_MEDIA_ID');
        return;
      }

      await _db.outboxUploadsDao.markCompleted(upload.id, serverMediaId);
      await (_db.update(_db.mediaAssets)
            ..where((m) => m.id.equals(mediaAsset.id)))
          .write(MediaAssetsCompanion(serverMediaId: Value(serverMediaId)));
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final terminal = status != null && status >= 400 && status < 500 && status != 401;
      if (terminal) {
        await _db.outboxUploadsDao.markFailed(upload.id, _errorLabel(status));
      } else {
        await _db.outboxUploadsDao.incrementAttempts(upload.id, e.toString());
      }
    }
  }

  static String _resolveRole(String eventType, String attachmentType) {
    if (eventType == 'incident.created') return 'incident_photo';
    if (attachmentType == 'selfie') return 'random_selfie';
    return 'checkpoint_photo';
  }

  static String _errorLabel(int? status) {
    switch (status) {
      case 404:
        return 'NOT_FOUND';
      case 422:
        return 'INVALID_PAYLOAD';
      case 403:
        return 'FORBIDDEN';
      default:
        return status == null ? 'UPLOAD_FAILED' : 'HTTP_$status';
    }
  }
}
