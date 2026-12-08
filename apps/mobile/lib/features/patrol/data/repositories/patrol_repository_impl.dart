import 'dart:convert';
import 'package:crypto/crypto.dart';

import 'package:drift/drift.dart';
import 'package:secpat_mobile/core/crypto/qr_signature_verifier.dart';
import 'package:secpat_mobile/core/database/app_database.dart' as db;
import 'package:secpat_mobile/core/database/dao/media_assets_dao.dart';
import 'package:secpat_mobile/core/database/dao/outbox_dao.dart';
import 'package:secpat_mobile/core/database/dao/outbox_uploads_dao.dart';
import 'package:secpat_mobile/core/sync/local_sequence_generator.dart';
import 'package:secpat_mobile/features/patrol/data/datasources/patrol_local_datasource.dart';
import 'package:secpat_mobile/features/patrol/data/datasources/patrol_remote_datasource.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/checkpoint.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_event.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/route.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/route_checkpoint.dart';
import 'package:secpat_mobile/features/patrol/domain/repositories/patrol_repository.dart';
import 'package:uuid/uuid.dart';

class PatrolRepositoryImpl implements PatrolRepository {
  final PatrolLocalDataSource _localDataSource;
  final OutboxDao _outboxDao;
  final MediaAssetsDao? _mediaAssetsDao;
  final OutboxUploadsDao? _outboxUploadsDao;
  final QrSignatureVerifier _qrVerifier;
  final LocalSequenceGenerator _sequenceGenerator;
  final Uuid _uuid;

  PatrolRepositoryImpl(
    this._localDataSource,
    PatrolRemoteDataSource remoteDataSource,
    this._outboxDao,
    this._sequenceGenerator, {
    MediaAssetsDao? mediaAssetsDao,
    OutboxUploadsDao? outboxUploadsDao,
    QrSignatureVerifier? qrVerifier,
  })  : _mediaAssetsDao = mediaAssetsDao,
        _outboxUploadsDao = outboxUploadsDao,
        _qrVerifier = qrVerifier ?? QrSignatureVerifier(),
        _uuid = const Uuid();

  // Patrol Session
  @override
  Future<PatrolSession?> getActivePatrolSession(String guardUserId) async {
    return _localDataSource.getActivePatrolSession(guardUserId);
  }

  @override
  Future<PatrolSession> startPatrolSession({
    required String dutySessionId,
    required String guardUserId,
    required String assignmentId,
    required String routeId,
    required int routeVersion,
    required String sequenceMode,
  }) async {
    final now = DateTime.now();
    final patrolSession = PatrolSession(
      id: _uuid.v7(),
      dutySessionId: dutySessionId,
      guardUserId: guardUserId,
      assignmentId: assignmentId,
      routeId: routeId,
      routeVersionSnapshot: routeVersion,
      runNumber: 1,
      sequenceModeSnapshot: sequenceMode,
      status: 'active',
      startedAtDevice: now,
    );

    await _localDataSource.insertPatrolSession(patrolSession);

    // Add to outbox for sync
    await _addToOutbox('patrol.start', {
      'patrol_session_id': patrolSession.id,
      'duty_session_id': dutySessionId,
      'guard_user_id': guardUserId,
      'assignment_id': assignmentId,
      'route_id': routeId,
      'route_version': routeVersion,
      'sequence_mode': sequenceMode,
      'started_at': now.toIso8601String(),
    });

    return patrolSession;
  }

  @override
  Future<PatrolSession> completePatrolSession(String patrolSessionId) async {
    final existing = await _localDataSource.getPatrolSession(patrolSessionId);
    if (existing == null) {
      throw Exception('Patrol session not found: $patrolSessionId');
    }

    final now = DateTime.now();
    final updated = existing.copyWith(
      status: 'completed',
      completedAtDevice: now,
    );

    await _localDataSource.updatePatrolSession(updated);

    // Add to outbox for sync
    await _addToOutbox('patrol.complete', {
      'patrol_session_id': patrolSessionId,
      'completed_at': now.toIso8601String(),
    });

    return updated;
  }

  @override
  Future<void> savePatrolSession(PatrolSession session) async {
    await _localDataSource.insertPatrolSession(session);
  }

  @override
  Stream<PatrolSession?> watchActivePatrolSession(String guardUserId) {
    return _localDataSource.watchActivePatrolSession(guardUserId);
  }

  // Patrol Events
  @override
  Future<PatrolEvent> recordPatrolEvent({
    required String patrolSessionId,
    required String checkpointId,
    required String guardUserId,
    required int sequenceNumber,
    required DateTime scannedAt,
    required bool photoRequired,
    String? photoMediaAssetId,
    String? photoPath,
    String? photoSha256,
    int? photoFileSize,
    String? selfiePath,
    String? selfieSha256,
    int? selfieFileSize,
    String? qrSignature,
    String? qrPublicKeyUsed,
    double? gpsLatitude,
    double? gpsLongitude,
    double? gpsAccuracyM,
  }) async {
    final idempotencyKey = _uuid.v7();
    final patrolEvent = PatrolEvent(
      id: _uuid.v7(),
      patrolSessionId: patrolSessionId,
      checkpointId: checkpointId,
      guardUserId: guardUserId,
      sequenceNumber: sequenceNumber,
      scannedAtDevice: scannedAt,
      photoRequired: photoRequired,
      photoMediaAssetId: photoMediaAssetId,
      photoPath: photoPath,
      photoSha256: photoSha256,
      selfiePath: selfiePath,
      selfieSha256: selfieSha256,
      qrSignature: qrSignature,
      qrPublicKeyUsed: qrPublicKeyUsed,
      gpsLatitude: gpsLatitude,
      gpsLongitude: gpsLongitude,
      gpsAccuracyM: gpsAccuracyM,
      status: 'checkpoint',
      idempotencyKey: idempotencyKey,
    );

    await _localDataSource.insertPatrolEvent(patrolEvent);

    final photoAssetId = await _insertMediaAsset(
      patrolEventId: patrolEvent.id,
      attachmentType: 'photo',
      filePath: photoPath,
      sha256: photoSha256,
      fileSize: photoFileSize,
    );
    final selfieAssetId = await _insertMediaAsset(
      patrolEventId: patrolEvent.id,
      attachmentType: 'selfie',
      filePath: selfiePath,
      sha256: selfieSha256,
      fileSize: selfieFileSize,
    );

    final mediaAssetIds = <String>[];
    if (photoAssetId != null) mediaAssetIds.add(photoAssetId);
    if (selfieAssetId != null) mediaAssetIds.add(selfieAssetId);

    await _addToOutbox(
      'patrol.checkpoint',
      {
        'patrol_event_id': patrolEvent.id,
        'patrol_session_id': patrolSessionId,
        'checkpoint_id': checkpointId,
        'guard_user_id': guardUserId,
        'sequence_number': sequenceNumber,
        'scanned_at': scannedAt.toIso8601String(),
        'photo_required': photoRequired,
        'photo_media_asset_id': photoAssetId ?? photoMediaAssetId,
        'photo_path': photoPath,
        'photo_sha256': photoSha256,
        'selfie_path': selfiePath,
        'selfie_sha256': selfieSha256,
        'qr_signature': qrSignature,
        'qr_public_key_used': qrPublicKeyUsed,
        'gps_latitude': gpsLatitude,
        'gps_longitude': gpsLongitude,
        'gps_accuracy_m': gpsAccuracyM,
        'idempotency_key': idempotencyKey,
      },
      idempotencyKey: idempotencyKey,
      mediaAssetIds: mediaAssetIds,
    );

    return patrolEvent;
  }

  Future<String?> _insertMediaAsset({
    required String patrolEventId,
    required String attachmentType,
    String? filePath,
    String? sha256,
    int? fileSize,
  }) async {
    final dao = _mediaAssetsDao;
    if (dao == null || filePath == null || sha256 == null) return null;

    final id = _uuid.v7();
    await dao.insertMediaAsset(db.MediaAssetsCompanion.insert(
      id: id,
      attachmentType: attachmentType,
      filePath: filePath,
      sha256: sha256,
      fileSize: fileSize ?? 0,
      createdAt: DateTime.now(),
      patrolEventId: Value(patrolEventId),
    ));
    return id;
  }

  @override
  Future<List<PatrolEvent>> getPatrolEvents(String patrolSessionId) async {
    return _localDataSource.getPatrolEvents(patrolSessionId);
  }

  @override
  Future<void> savePatrolEvent(PatrolEvent event) async {
    await _localDataSource.insertPatrolEvent(event);
  }

  // Checkpoints
  @override
  Future<Checkpoint?> getCheckpoint(String id) async {
    return _localDataSource.getCheckpoint(id);
  }

  @override
  Future<List<Checkpoint>> getCheckpointsByRoute(String routeId) async {
    return _localDataSource.getCheckpointsByRoute(routeId);
  }

  @override
  Future<void> saveCheckpoint(Checkpoint checkpoint) async {
    await _localDataSource.insertCheckpoint(checkpoint);
  }

  // Routes
  @override
  Future<Route?> getRoute(String id) async {
    return _localDataSource.getRoute(id);
  }

  @override
  Future<List<RouteCheckpoint>> getRouteCheckpoints(String routeId) async {
    return _localDataSource.getRouteCheckpoints(routeId);
  }

  @override
  Future<void> saveRoute(Route route) async {
    await _localDataSource.insertRoute(route);
  }

  @override
  Future<void> saveRouteCheckpoints(List<RouteCheckpoint> checkpoints) async {
    await _localDataSource.insertRouteCheckpoints(checkpoints);
  }

  // QR Validation
  @override
  Future<bool> validateQrSignature({
    required String checkpointId,
    required String payload,
    required String signature,
    required String publicKey,
  }) async {
    return _qrVerifier.verify(
      payload: payload,
      signature: signature,
      publicKey: publicKey,
    );
  }

  Future<void> _addToOutbox(
    String eventType,
    Map<String, dynamic> payload, {
    String? idempotencyKey,
    Map<String, dynamic>? additionalFields,
    List<String>? mediaAssetIds,
  }) async {
    final key = idempotencyKey ?? _uuid.v7();
    final now = DateTime.now().toUtc();
    final localSequence = await _sequenceGenerator.next();
    final recordedAtDevice = now;

    // Add metadata to payload
    final fullPayload = {
      ...payload,
      'idempotency_key': key,
      'local_sequence': localSequence,
      'recorded_at_device': recordedAtDevice.toIso8601String(),
      'device_timezone': now.timeZoneName,
      'schema_version': 1,
      if (additionalFields != null) ...additionalFields,
    };

    final payloadJson = jsonEncode(fullPayload);
    final payloadHash = sha256.convert(utf8.encode(payloadJson)).toString();

    final outboxId = _uuid.v7();
    await _outboxDao.insertOutbox(db.OutboxCompanion.insert(
      id: outboxId,
      eventType: eventType,
      payloadJson: payloadJson,
      idempotencyKey: key,
      status: const Value('pending'),
      attempts: const Value(0),
      createdAt: now,
      localSequence: Value(localSequence),
      payloadHash: Value(payloadHash),
      recordedAtDevice: Value(recordedAtDevice),
      deviceTimezone: Value(now.timeZoneName),
      schemaVersion: const Value(1),
    ));

    // Enqueue media uploads if any
    if (mediaAssetIds != null && mediaAssetIds.isNotEmpty) {
      for (final assetId in mediaAssetIds) {
        await _enqueueMediaUpload(assetId, outboxId);
      }
    }
  }

  Future<void> _enqueueMediaUpload(String mediaAssetId, String outboxId) async {
    final dao = _outboxUploadsDao;
    if (dao == null) return;

    // Check if already enqueued
    final existing = await dao.getOutboxUpload(mediaAssetId);
    if (existing != null) return;

    await dao.insertOutboxUpload(db.OutboxUploadsCompanion(
      id: Value(_uuid.v7()),
      outboxId: Value(outboxId),
      mediaAssetId: Value(mediaAssetId),
      status: const Value('pending'),
      attempts: const Value(0),
      createdAt: Value(DateTime.now().toUtc()),
    ));
  }
}