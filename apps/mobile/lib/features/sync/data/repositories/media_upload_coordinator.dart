import 'dart:convert';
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
  /// Maksimal tiga upload berjalan bersamaan agar jaringan buruk tetap responsif.
  Future<int> processPendingUploads({int limit = 10}) async {
    final pending = await _db.outboxUploadsDao.getPendingUploads(limit: limit);
    var processed = 0;
    for (var i = 0; i < pending.length; i += 3) {
      final chunk = pending.skip(i).take(3).toList();
      await Future.wait(chunk.map(_processSingleUpload));
      processed += chunk.length;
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
    final ownerEventId = await _ownerEventId(outboxEntry);

    // Patrol media must be linked to its server event. Uploading before the
    // mapping exists creates evidence nobody can attribute; wait instead.
    // An outbox entry without a patrol_event_id is not media-bearing, so it
    // keeps the legacy fail-open behavior.
    final expectsOwnerLink = await _declaresPatrolEvent(outboxEntry);
    if (expectsOwnerLink) {
      if (outboxEntry.status == 'rejected') {
        await _db.outboxUploadsDao.markFailed(upload.id, 'OWNER_EVENT_REJECTED');
        return;
      }
      if (ownerEventId == null) {
        await _db.outboxUploadsDao
            .incrementAttempts(upload.id, 'OWNER_EVENT_NOT_READY');
        return;
      }
    }

    try {
      final result = await _remoteDataSource.createMediaUpload(
        mediaId: mediaAsset.id,
        mediaRole: role,
        mimeType: 'image/jpeg',
        sizeBytes: mediaAsset.fileSize,
        sha256: mediaAsset.sha256,
        ownerEventId: ownerEventId,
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
        patrolEventId: ownerEventId,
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

  /// Whether this outbox entry carries a local patrol event id that must be
  /// mapped to a server event before media can be linked.
  Future<bool> _declaresPatrolEvent(OutboxData outboxEntry) async {
    if (!outboxEntry.eventType.startsWith('patrol.')) return false;
    try {
      final payload = jsonDecode(outboxEntry.payloadJson);
      return payload is Map && payload.containsKey('patrol_event_id');
    } on FormatException {
      return false;
    }
  }

  /// The server event id mapped from this outbox entry's local event id, so
  /// uploaded media can be linked to the patrol event on the server.
  Future<String?> _ownerEventId(OutboxData outboxEntry) async {
    if (!outboxEntry.eventType.startsWith('patrol.')) return null;
    try {
      final payload = jsonDecode(outboxEntry.payloadJson);
      if (payload is! Map) return null;
      final localEventId = payload['patrol_event_id']?.toString();
      if (localEventId == null || localEventId.isEmpty) return null;
      final raw = await _db.syncStateDao.getSyncState('patrol_event_id_map');
      if (raw == null || raw.isEmpty) return null;
      final mapping = jsonDecode(raw);
      if (mapping is! Map) return null;
      final serverEventId = mapping[localEventId]?.toString();
      return serverEventId == null || serverEventId.isEmpty
          ? null
          : serverEventId;
    } on FormatException {
      return null;
    }
  }

  static String _resolveRole(String eventType, String attachmentType) {
    if (attachmentType == 'finding_photo') return 'finding_photo';
    if (attachmentType == 'finding_resolution_photo') {
      return 'finding_resolution_photo';
    }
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
