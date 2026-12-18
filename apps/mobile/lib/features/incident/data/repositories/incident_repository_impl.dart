import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'package:secpat_mobile/core/database/app_database.dart' as db;
import 'package:secpat_mobile/core/database/dao/media_assets_dao.dart';
import 'package:secpat_mobile/core/database/dao/outbox_dao.dart';
import 'package:secpat_mobile/core/database/dao/outbox_uploads_dao.dart';
import 'package:secpat_mobile/core/sync/local_sequence_generator.dart';
import 'package:secpat_mobile/features/incident/data/datasources/incident_local_datasource.dart';
import 'package:secpat_mobile/features/incident/data/models/incident_detail.dart';
import 'package:secpat_mobile/features/incident/data/datasources/incident_remote_datasource.dart';
import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';
import 'package:secpat_mobile/features/incident/domain/repositories/incident_repository.dart';

class IncidentRepositoryImpl implements IncidentRepository {
  final IncidentLocalDataSource _localDataSource;
  final OutboxDao _outboxDao;
  final MediaAssetsDao _mediaAssetsDao;
  final OutboxUploadsDao? _outboxUploadsDao;
  final IncidentRemoteDataSource? _remoteDataSource;
  final LocalSequenceGenerator _sequenceGenerator;
  final Uuid _uuid;

  IncidentRepositoryImpl(
    this._localDataSource,
    this._outboxDao,
    this._mediaAssetsDao,
    this._sequenceGenerator, {
    OutboxUploadsDao? outboxUploadsDao,
    IncidentRemoteDataSource? remoteDataSource,
  }) : _outboxUploadsDao = outboxUploadsDao,
       _remoteDataSource = remoteDataSource,
       _uuid = const Uuid();

  @override
  Future<Incident> createIncident(CreateIncidentParams params) async {
    final idempotencyKey = _uuid.v7();
    final now = DateTime.now().toUtc();

    final incident = Incident(
      id: _uuid.v7(),
      title: params.title,
      description: params.description,
      status: 'submitted',
      priorityId: params.priorityId,
      reporterUserId: params.reporterUserId,
      dutySessionId: params.dutySessionId,
      patrolSessionId: params.patrolSessionId,
      checkpointId: params.checkpointId,
      buildingId: params.buildingId,
      zoneId: params.zoneId,
      roomId: params.roomId,
      occurredAtDevice: params.occurredAtDevice,
      reportedAtDevice: now,
      latitude: params.latitude,
      longitude: params.longitude,
      gpsAccuracyM: params.gpsAccuracyM,
      idempotencyKey: idempotencyKey,
    );

    await _localDataSource.insertIncident(incident);

    // Insert photos if any
    final photoMediaAssetIds = <String>[];
    for (final photo in params.photos) {
      final mediaAssetId = _uuid.v7();
      await _insertMediaAsset(
        mediaAssetId: mediaAssetId,
        incidentId: incident.id,
        attachmentType: 'photo',
        filePath: photo.filePath,
        sha256: photo.sha256,
        fileSize: photo.fileSize,
        caption: photo.caption,
      );
      photoMediaAssetIds.add(mediaAssetId);
    }

    // Enqueue outbox event, then link any photo uploads to it.
    final outboxId = await _addToOutbox('incident.created', {
      'incident_id': incident.id,
      'title': incident.title,
      'description': incident.description,
      'status': incident.status,
      'priority_id': incident.priorityId,
      'reporter_user_id': incident.reporterUserId,
      'duty_session_id': incident.dutySessionId,
      'patrol_session_id': incident.patrolSessionId,
      'checkpoint_id': incident.checkpointId,
      'building_id': incident.buildingId,
      'zone_id': incident.zoneId,
      'room_id': incident.roomId,
      'occurred_at_device': incident.occurredAtDevice?.toIso8601String(),
      'reported_at_device': incident.reportedAtDevice?.toIso8601String(),
      'latitude': incident.latitude,
      'longitude': incident.longitude,
      'gps_accuracy_m': incident.gpsAccuracyM,
      'photo_media_asset_ids': photoMediaAssetIds,
      'idempotency_key': idempotencyKey,
    });

    final uploadsDao = _outboxUploadsDao;
    if (uploadsDao != null && photoMediaAssetIds.isNotEmpty) {
      for (final assetId in photoMediaAssetIds) {
        await uploadsDao.insertOutboxUpload(
          db.OutboxUploadsCompanion(
            id: Value(_uuid.v7()),
            outboxId: Value(outboxId),
            mediaAssetId: Value(assetId),
            status: const Value('pending'),
            attempts: const Value(0),
            createdAt: Value(now),
          ),
        );
      }
    }

    return incident;
  }

  Future<String?> _insertMediaAsset({
    required String mediaAssetId,
    required String incidentId,
    required String attachmentType,
    required String filePath,
    required String sha256,
    required int fileSize,
    String? caption,
  }) async {
    await _mediaAssetsDao.insertMediaAsset(
      db.MediaAssetsCompanion.insert(
        id: mediaAssetId,
        incidentId: Value(incidentId),
        attachmentType: attachmentType,
        filePath: filePath,
        sha256: sha256,
        fileSize: fileSize,
        caption: Value(caption),
        createdAt: DateTime.now().toUtc(),
      ),
    );
    return mediaAssetId;
  }

  @override
  Future<List<IncidentPriority>> getPriorities() async {
    return _localDataSource.getPriorities();
  }

  @override
  Future<List<Incident>> getIncidentHistory({
    String? userId,
    DateTime? from,
    DateTime? to,
  }) async {
    final remote = _remoteDataSource;
    if (remote != null) {
      try {
        final incidents = await remote.getMyIncidents(
          userId ?? '',
          from: from,
          to: to,
        );
        for (final incident in incidents) {
          await upsertIncident(incident);
        }
        return incidents;
      } catch (_) {
        // Fall through to the local cache when offline.
      }
    }
    if (userId == null) return _localDataSource.getOpenIncidents();
    return _localDataSource.getIncidentsByUser(userId);
  }

  @override
  Future<IncidentDetail> getIncidentDetail(String incidentId) async {
    final remote = _remoteDataSource;
    if (remote != null) {
      try {
        return await remote.getIncidentDetail(incidentId);
      } on IncidentDetailRequestException {
        // Server menolak atau gagal: teruskan sebagai error agar pengguna
        // dapat mencoba lagi, bukan menampilkan cache sebagai detail lengkap.
        rethrow;
      } catch (_) {
        // Gangguan jaringan: pakai data tersimpan bila ada.
      }
    }
    final cached = await _localDataSource.getIncident(incidentId);
    if (cached == null) {
      throw Exception('Detail insiden tidak tersedia di perangkat.');
    }
    return IncidentDetail(incident: cached, fromCache: true);
  }

  @override
  Future<List<Incident>> getMyIncidents(String userId) async {
    return _localDataSource.getIncidentsByUser(userId);
  }

  @override
  Future<List<Incident>> getUrgentIncidents() async {
    final priorities = await _localDataSource.getPriorities();
    IncidentPriority? urgentPriority;
    for (final priority in priorities) {
      if (priority.code == 'urgent') {
        urgentPriority = priority;
        break;
      }
    }
    if (urgentPriority == null) {
      // Prioritas urgent belum tersinkron lokal. Server sudah menyaring
      // mana yang urgent saat pull, jadi tampilkan semua insiden terbuka.
      return _localDataSource.getOpenIncidents();
    }
    return _localDataSource.getOpenIncidentsForPriority(urgentPriority.id);
  }

  @override
  Future<void> upsertIncident(Incident incident) async {
    final existing = await _localDataSource.getIncident(incident.id);
    if (existing != null) {
      await _localDataSource.updateIncident(incident);
    } else {
      await _localDataSource.insertIncident(incident);
    }
  }

  @override
  Future<void> acknowledgeIncident(String incidentId) async {
    final now = DateTime.now().toUtc();

    final incident = await _localDataSource.getIncident(incidentId);
    if (incident == null) {
      throw Exception('Incident not found');
    }

    if (incident.acknowledgementState == 'syncing' ||
        incident.acknowledgementState == 'acknowledged') {
      return;
    }

    await _localDataSource.updateAcknowledgement(
      incidentId,
      state: 'syncing',
      acknowledgedAtDevice: now,
    );

    await _addToOutbox('incident.acknowledged', {
      'incident_id': incidentId,
      'acknowledged_at_device': now.toIso8601String(),
      'idempotency_key': _uuid.v7(),
    });
  }

  Future<String> _addToOutbox(
    String eventType,
    Map<String, dynamic> payload,
  ) async {
    final now = DateTime.now().toUtc();
    final localSequence = await _sequenceGenerator.next();

    final fullPayload = {
      ...payload,
      'local_sequence': localSequence,
      'recorded_at_device': now.toIso8601String(),
      'device_timezone': now.timeZoneName,
      'schema_version': 1,
    };

    final payloadJson = jsonEncode(fullPayload);
    final payloadHash = sha256.convert(utf8.encode(payloadJson)).toString();

    final outboxId = _uuid.v7();
    await _outboxDao.insertOutbox(
      db.OutboxCompanion.insert(
        id: outboxId,
        eventType: eventType,
        payloadJson: payloadJson,
        idempotencyKey: payload['idempotency_key'] ?? _uuid.v7(),
        status: const Value('pending'),
        attempts: const Value(0),
        createdAt: now,
        localSequence: Value(localSequence),
        payloadHash: Value(payloadHash),
        recordedAtDevice: Value(now),
        deviceTimezone: Value(now.timeZoneName),
        schemaVersion: const Value(1),
      ),
    );
    return outboxId;
  }
}
