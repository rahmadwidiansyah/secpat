import 'dart:convert';
import 'package:crypto/crypto.dart';

import 'package:drift/drift.dart';
import 'package:secpat_mobile/core/crypto/qr_signature_verifier.dart';
import 'package:secpat_mobile/core/database/app_database.dart' as db;
import 'package:secpat_mobile/core/database/dao/media_assets_dao.dart';
import 'package:secpat_mobile/core/database/dao/outbox_dao.dart';
import 'package:secpat_mobile/core/database/dao/outbox_uploads_dao.dart';
import 'package:secpat_mobile/core/database/dao/sync_state_dao.dart';
import 'package:secpat_mobile/core/sync/local_sequence_generator.dart';
import 'package:secpat_mobile/features/patrol/data/datasources/patrol_local_datasource.dart';
import 'package:secpat_mobile/features/patrol/data/datasources/patrol_remote_datasource.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/checkpoint.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/checklist_item.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_event.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_finding.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/route.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/route_checkpoint.dart';
import 'package:secpat_mobile/features/patrol/domain/repositories/patrol_repository.dart';
import 'package:secpat_mobile/features/patrol/domain/selfie_plan.dart';
import 'package:uuid/uuid.dart';

class PatrolRepositoryImpl implements PatrolRepository {
  final PatrolLocalDataSource _localDataSource;
  final OutboxDao _outboxDao;
  final MediaAssetsDao? _mediaAssetsDao;
  final OutboxUploadsDao? _outboxUploadsDao;
  final SyncStateDao? _syncStateDao;
  final QrSignatureVerifier _qrVerifier;
  final LocalSequenceGenerator _sequenceGenerator;
  final Future<bool> Function(String dutySessionId)? _dutyServerConfirmed;
  final Uuid _uuid;

  PatrolRepositoryImpl(
    this._localDataSource,
    PatrolRemoteDataSource remoteDataSource,
    this._outboxDao,
    this._sequenceGenerator, {
    MediaAssetsDao? mediaAssetsDao,
    OutboxUploadsDao? outboxUploadsDao,
    SyncStateDao? syncStateDao,
    QrSignatureVerifier? qrVerifier,
    Future<bool> Function(String dutySessionId)? dutyServerConfirmed,
  })  : _mediaAssetsDao = mediaAssetsDao,
        _outboxUploadsDao = outboxUploadsDao,
        _syncStateDao = syncStateDao,
        _qrVerifier = qrVerifier ?? QrSignatureVerifier(),
        _dutyServerConfirmed = dutyServerConfirmed,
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
    if (_dutyServerConfirmed != null && !await _dutyServerConfirmed(dutySessionId)) {
      throw Exception(
        'DUTY_NOT_SERVER_CONFIRMED: Mulai patroli memerlukan duty yang sudah diterima server.',
      );
    }

    // Never create a second active run for the same duty: a retried tap would
    // leave the old run active and block check-out.
    final existing =
        await _localDataSource.getActivePatrolSessionForDuty(dutySessionId);
    if (existing != null) {
      if (existing.routeId != routeId) {
        // One route runs at a time; the UI disables the other route buttons.
        throw Exception(
          'PATROL_IN_PROGRESS: Selesaikan patroli rute ${existing.routeId} terlebih dahulu.',
        );
      }
      // A crash between the session insert and the outbox insert would
      // otherwise strand the run forever: retries keep returning `existing`
      // and nothing is ever synced.
      await _ensureStartQueued(
        existing,
        routeId: routeId,
        routeVersion: routeVersion,
        sequenceMode: sequenceMode,
      );
      return existing;
    }

    final now = DateTime.now();
    final runNumber = await _localDataSource
            .countPatrolSessionsForDutyRoute(dutySessionId, routeId) +
        1;
    final patrolSession = PatrolSession(
      id: _uuid.v7(),
      dutySessionId: dutySessionId,
      guardUserId: guardUserId,
      assignmentId: assignmentId,
      routeId: routeId,
      routeVersionSnapshot: routeVersion,
      runNumber: runNumber,
      sequenceModeSnapshot: sequenceMode,
      status: 'active',
      startedAtDevice: now,
    );

    await _localDataSource.insertPatrolSession(patrolSession);

    // Pick this run's random selfie checkpoints on device so the patrol can
    // start offline. The server re-validates count and eligibility.
    List<String> selfieChallenges = const [];
    try {
      selfieChallenges = await _buildSelfiePlan(routeId);
    } catch (_) {
      // Never block a patrol start on the optional selfie plan.
    }

    // Add to outbox for sync
    await _addToOutbox('patrol.start', {
      'patrol_session_id': patrolSession.id,
      'duty_session_id': dutySessionId,
      'guard_user_id': guardUserId,
      'assignment_id': assignmentId,
      'route_id': routeId,
      'route_version': routeVersion,
      'sequence_mode': sequenceMode,
      'selfie_challenges': selfieChallenges,
      'started_at': now.toIso8601String(),
    });

    return patrolSession;
  }

  /// Re-enqueues `patrol.start` when a previous attempt left an active local
  /// session without a pending outbox entry.
  Future<void> _ensureStartQueued(
    PatrolSession session, {
    required String routeId,
    required int routeVersion,
    required String sequenceMode,
  }) async {
    // Already accepted by the server (mapping exists): nothing to re-queue.
    final mappingRaw = await _syncStateDao?.getSyncState('patrol_id_map');
    if (mappingRaw != null && mappingRaw.contains(session.id)) return;

    final pending = await _outboxDao.getPendingOutbox(limit: 200);
    final hasStart = pending.any(
      (entry) =>
          entry.eventType == 'patrol.start' &&
          entry.payloadJson.contains(session.id),
    );
    if (hasStart) return;

    await _addToOutbox('patrol.start', {
      'patrol_session_id': session.id,
      'duty_session_id': session.dutySessionId,
      'guard_user_id': session.guardUserId,
      'assignment_id': session.assignmentId,
      'route_id': routeId,
      'route_version': routeVersion,
      'sequence_mode': sequenceMode,
      'selfie_challenges': await _readSelfiePlan(routeId),
      'started_at': (session.startedAtDevice ?? DateTime.now()).toIso8601String(),
    });
  }

  Future<List<String>> _readSelfiePlan(String routeId) async {
    final route = await _localDataSource.getRoute(routeId);
    return route?.selfieChallengeCheckpointIds ?? const [];
  }

  /// Chooses challenge checkpoints from the route bounds and the eligible pool
  /// cached by master sync, and persists them on the local route row so the
  /// existing offline scan flow can prompt for them.
  Future<List<String>> _buildSelfiePlan(String routeId) async {
    final stateDao = _syncStateDao;
    final route = await _localDataSource.getRoute(routeId);
    if (stateDao == null || route == null) return const [];

    final raw = await stateDao.getSyncState('selfie_eligible_$routeId');
    final eligible = <String>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          eligible.addAll(decoded.map((e) => e.toString()));
        }
      } on FormatException {
        // Ignore a corrupt cache; the server still creates a plan.
      }
    }

    final plan = generateSelfiePlan(
      eligible: eligible,
      min: route.selfieMin,
      max: route.selfieMax,
    );

    await _localDataSource.insertRoute(
      route.copyWith(selfieChallengeCheckpointIds: plan),
    );

    return plan;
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
    await _localDataSource.completeActivePatrolSessionsForDuty(
      existing.dutySessionId,
      now,
    );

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
    String? photoUnavailableReason,
    String? selfiePath,
    String? selfieSha256,
    int? selfieFileSize,
    String? selfieUnavailableReason,
    String? qrSignature,
    String? qrPublicKeyUsed,
    double? gpsLatitude,
    double? gpsLongitude,
    double? gpsAccuracyM,
    int dwellSeconds = 0,
    List<CapturedPhoto> extraPhotos = const [],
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
    final extraPhotoAssetIds = <String>[];
    for (final photo in extraPhotos) {
      final assetId = await _insertMediaAsset(
        patrolEventId: patrolEvent.id,
        attachmentType: 'photo',
        filePath: photo.path,
        sha256: photo.sha256,
        fileSize: photo.fileSize,
      );
      if (assetId != null) {
        extraPhotoAssetIds.add(assetId);
        mediaAssetIds.add(assetId);
      }
    }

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
        'photo_media_asset_ids': [if (photoAssetId != null) photoAssetId, ...extraPhotoAssetIds],
        'photo_path': photoPath,
        'photo_sha256': photoSha256,
        'photo_status': (photoAssetId ?? photoMediaAssetId) != null
            ? 'captured'
            : (photoUnavailableReason != null ? 'unavailable' : null),
        'photo_unavailable_reason': photoUnavailableReason,
        'selfie_path': selfiePath,
        'selfie_sha256': selfieSha256,
        'selfie_status': selfieAssetId != null
            ? 'captured'
            : (selfieUnavailableReason != null ? 'unavailable' : null),
        'selfie_unavailable_reason': selfieUnavailableReason,
        'qr_signature': qrSignature,
        'qr_public_key_used': qrPublicKeyUsed,
        'gps_latitude': gpsLatitude,
        'gps_longitude': gpsLongitude,
        'gps_accuracy_m': gpsAccuracyM,
        'dwell_seconds': dwellSeconds,
        'idempotency_key': idempotencyKey,
      },
      idempotencyKey: idempotencyKey,
      mediaAssetIds: mediaAssetIds,
    );

    return patrolEvent;
  }

  Future<String?> _insertMediaAsset({
    String? patrolEventId,
    String? patrolFindingId,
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
      patrolFindingId: Value(patrolFindingId),
    ));
    return id;
  }

  static const _urgencies = {'low', 'medium', 'high', 'urgent'};

  @override
  Future<PatrolFinding> recordFinding({
    required String patrolSessionId,
    String? checkpointId,
    required String note,
    required String urgency,
    required String handlingStatus,
    String? resolutionNote,
    required DateTime occurredAt,
    List<CapturedPhoto> photos = const [],
    List<CapturedPhoto> resolutionPhotos = const [],
  }) async {
    final trimmedNote = note.trim();
    if (trimmedNote.isEmpty) {
      throw Exception('FINDING_NOTE_REQUIRED');
    }
    if (!_urgencies.contains(urgency)) {
      throw Exception('FINDING_URGENCY_INVALID');
    }
    if (handlingStatus != 'open' && handlingStatus != 'resolved') {
      throw Exception('FINDING_HANDLING_STATUS_INVALID');
    }

    final trimmedResolution = resolutionNote?.trim();
    if (handlingStatus == 'resolved') {
      if (trimmedResolution == null || trimmedResolution.isEmpty) {
        throw Exception('RESOLUTION_NOTE_REQUIRED');
      }
    } else {
      if (trimmedResolution != null && trimmedResolution.isNotEmpty) {
        throw Exception('RESOLUTION_NOTE_NOT_ALLOWED');
      }
      if (resolutionPhotos.isNotEmpty) {
        throw Exception('RESOLUTION_PHOTO_NOT_ALLOWED');
      }
    }

    final findingId = _uuid.v7();
    final finding = PatrolFinding(
      id: findingId,
      patrolSessionId: patrolSessionId,
      checkpointId: checkpointId,
      source: 'manual',
      note: trimmedNote,
      urgency: urgency,
      handlingStatus: handlingStatus,
      resolutionNote:
          handlingStatus == 'resolved' ? trimmedResolution : null,
      resolvedAt: handlingStatus == 'resolved' ? occurredAt : null,
      occurredAtDevice: occurredAt,
    );

    await _localDataSource.insertFinding(finding);

    final photoIds = await _insertFindingPhotos(
      findingId,
      'finding_photo',
      photos,
    );
    final resolutionIds = await _insertFindingPhotos(
      findingId,
      'finding_resolution_photo',
      resolutionPhotos,
    );

    await _addToOutbox(
      'patrol.finding_created',
      {
        'finding_id': findingId,
        'patrol_session_id': patrolSessionId,
        if (checkpointId != null) 'checkpoint_id': checkpointId,
        'note': trimmedNote,
        'urgency': urgency,
        'handling_status': handlingStatus,
        'resolution_note':
            handlingStatus == 'resolved' ? trimmedResolution : null,
        'occurred_at_device': occurredAt.toIso8601String(),
        'photo_media_ids': photoIds,
        'resolution_photo_media_ids': resolutionIds,
      },
      idempotencyKey: findingId,
      mediaAssetIds: [...photoIds, ...resolutionIds],
    );

    return finding;
  }

  Future<List<String>> _insertFindingPhotos(
    String findingId,
    String attachmentType,
    List<CapturedPhoto> photos,
  ) async {
    final ids = <String>[];
    for (final photo in photos) {
      final assetId = await _insertMediaAsset(
        patrolFindingId: findingId,
        attachmentType: attachmentType,
        filePath: photo.path,
        sha256: photo.sha256,
        fileSize: photo.fileSize,
      );
      if (assetId != null) ids.add(assetId);
    }
    return ids;
  }

  @override
  Future<List<PatrolFinding>> getFindings(String patrolSessionId) {
    return _localDataSource.getFindings(patrolSessionId);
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

  @override
  Future<void> recordChecklistResults({
    required String patrolSessionId,
    required String checkpointId,
    required List<ChecklistResult> results,
    required DateTime checkedAt,
  }) async {
    final prepared = <ChecklistResult>[];
    final mediaAssetIds = <String>[];

    for (final result in results) {
      if (result.result != 'fail') {
        prepared.add(result);
        continue;
      }

      final note = result.note?.trim() ?? '';
      if (note.isEmpty) throw Exception('FINDING_NOTE_REQUIRED');
      final urgency = result.urgency;
      if (urgency == null || !_urgencies.contains(urgency)) {
        throw Exception('FINDING_URGENCY_REQUIRED');
      }
      final resolutionNote = result.resolutionNote?.trim();
      if (result.handlingStatus == 'resolved') {
        if (resolutionNote == null || resolutionNote.isEmpty) {
          throw Exception('RESOLUTION_NOTE_REQUIRED');
        }
      } else {
        if (resolutionNote != null && resolutionNote.isNotEmpty) {
          throw Exception('RESOLUTION_NOTE_NOT_ALLOWED');
        }
        if (result.resolutionPhotos.isNotEmpty) {
          throw Exception('RESOLUTION_PHOTO_NOT_ALLOWED');
        }
      }

      final findingId = result.findingId ?? _uuid.v7();
      await _localDataSource.insertFinding(PatrolFinding(
        id: findingId,
        patrolSessionId: patrolSessionId,
        checkpointId: checkpointId,
        source: 'checklist',
        note: note,
        urgency: urgency,
        handlingStatus: result.handlingStatus,
        resolutionNote:
            result.handlingStatus == 'resolved' ? resolutionNote : null,
        resolvedAt:
            result.handlingStatus == 'resolved' ? checkedAt : null,
        occurredAtDevice: checkedAt,
      ));

      final photoIds =
          await _insertFindingPhotos(findingId, 'finding_photo', result.photos);
      final resolutionIds = await _insertFindingPhotos(
        findingId,
        'finding_resolution_photo',
        result.resolutionPhotos,
      );
      mediaAssetIds.addAll([...photoIds, ...resolutionIds]);

      prepared.add(result.copyWith(
        findingId: findingId,
        photoMediaIds: photoIds,
        resolutionPhotoMediaIds: resolutionIds,
      ));
    }

    await _addToOutbox(
      'patrol.checklist',
      {
        'patrol_session_id': patrolSessionId,
        'checkpoint_id': checkpointId,
        'checked_at': checkedAt.toIso8601String(),
        'results': prepared.map((result) => result.toJson()).toList(),
      },
      mediaAssetIds: mediaAssetIds,
    );
  }

  @override
  Future<List<ChecklistItem>> getChecklistItems(String checkpointId) {
    return _localDataSource.getChecklistItems(checkpointId);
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