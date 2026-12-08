import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:dio/dio.dart';
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/core/database/dao/incidents_dao.dart';
import 'package:secpat_mobile/core/database/dao/outbox_dao.dart';
import 'package:secpat_mobile/core/database/dao/sync_state_dao.dart';
import 'package:uuid/uuid.dart';

import '../datasources/sync_remote_datasource.dart';
import '../../domain/repositories/sync_repository.dart';
import 'media_upload_coordinator.dart';
import 'sync_pull_coordinator.dart';

typedef SyncDeviceIdProvider = Future<String?> Function();
typedef UrgentIncidentPuller = Future<void> Function();

class SyncRepositoryImpl implements SyncRepository {
  static const _supportedCheckpointEvents = {
    'patrol.checkpoint',
    'patrol.checkpoint_scanned',
  };
  static const _supportedPatrolStartEvents = {'patrol.start', 'patrol.started'};
  static const _supportedPatrolCompleteEvents = {
    'patrol.complete',
    'patrol.completed',
  };
  static const _supportedDutyStartEvents = {'duty.started', 'duty.start'};
  static const _supportedDutyEndEvents = {
    'duty.end_requested',
    'duty.ended',
    'duty.completed',
  };
  static const _supportedIncidentCreateEvents = {'incident.created'};
  static const _supportedIncidentAckEvents = {'incident.acknowledged'};
  static const _supportedIncidentBroadcastEvents = {'incident.urgent_broadcast'};
  static const _supportedFaceVerificationEvents = {
    'face.verification_recorded',
  };

  final OutboxDao _outboxDao;
  final SyncStateDao _syncStateDao;
  final SyncRemoteDataSource _remoteDataSource;
  final SyncDeviceIdProvider _deviceIdProvider;
  final SyncPullCoordinator? _pullCoordinator;
  final MediaUploadCoordinator? _mediaUploadCoordinator;
  final UrgentIncidentPuller? _urgentIncidentPuller;
  final IncidentsDao? _incidentsDao;
  final Uuid _uuid;

  bool _syncing = false;
  bool _syncRequestedAgain = false;

  SyncRepositoryImpl({
    required OutboxDao outboxDao,
    required SyncStateDao syncStateDao,
    required SyncRemoteDataSource remoteDataSource,
    required SyncDeviceIdProvider deviceIdProvider,
    SyncPullCoordinator? pullCoordinator,
    MediaUploadCoordinator? mediaUploadCoordinator,
    UrgentIncidentPuller? urgentIncidentPuller,
    IncidentsDao? incidentsDao,
    Uuid uuid = const Uuid(),
  })  : _outboxDao = outboxDao,
        _syncStateDao = syncStateDao,
        _remoteDataSource = remoteDataSource,
        _deviceIdProvider = deviceIdProvider,
        _pullCoordinator = pullCoordinator,
        _mediaUploadCoordinator = mediaUploadCoordinator,
        _urgentIncidentPuller = urgentIncidentPuller,
        _incidentsDao = incidentsDao,
        _uuid = uuid;

  @override
  Future<void> enqueue(
    String eventType,
    Map<String, dynamic> payload,
    String idempotencyKey,
  ) async {
    await _outboxDao.insertOutbox(OutboxCompanion.insert(
      id: _uuid.v7(),
      eventType: eventType,
      payloadJson: jsonEncode(payload),
      idempotencyKey: idempotencyKey,
      status: const Value('pending'),
      attempts: const Value(0),
      createdAt: DateTime.now().toUtc(),
    ));
  }

  @override
  Future<int> getPendingCount() async {
    return _outboxDao.getPendingCount();
  }

  @override
  Future<SyncResult> syncAll() async {
    if (_syncing) {
      _syncRequestedAgain = true;
      return const SyncResult(alreadyRunning: true);
    }

    _syncing = true;
    try {
      final pushed = await _syncAllOnce();
      final pullCoordinator = _pullCoordinator;
      if (pullCoordinator == null) return pushed;

      try {
        await pullCoordinator.syncPull(
          recoverFromExpiredCursor: () => pullCoordinator.recoverFromExpiredCursor(),
        );
      } catch (e) {
        // Pull failed but push succeeded - still process media uploads
      }

      // Process media uploads for synced events
      if (_mediaUploadCoordinator != null) {
        try {
          await _mediaUploadCoordinator.processPendingUploads(limit: 20);
        } catch (e) {
          // Media upload failures don't fail the sync
        }
      }

      // Urgent incident inbox fallback (pull): fresh urgent broadcasts land
      // in the local DB so the inbox can render offline. FCM push replaces
      // this in Phase 3.
      final urgentIncidentPuller = _urgentIncidentPuller;
      if (urgentIncidentPuller != null) {
        try {
          await urgentIncidentPuller();
        } catch (e) {
          // Urgent pull failures don't fail the sync
        }
      }

      return pushed;
    } finally {
      _syncing = false;
      if (_syncRequestedAgain) {
        _syncRequestedAgain = false;
      }
    }
  }

  Future<SyncResult> _syncAllOnce() async {
    final allPending = await _outboxDao.getPendingOutbox(limit: 50);
    if (allPending.isEmpty) return const SyncResult();

    final retrySchedule = await _readRetrySchedule();
    final now = DateTime.now().toUtc();
    final pending = allPending.where((entry) {
      final scheduled = retrySchedule[entry.id];
      final nextAttemptAtRaw = scheduled?['next_attempt_at']?.toString();
      if (nextAttemptAtRaw == null || nextAttemptAtRaw.isEmpty) return true;
      final nextAttemptAt = DateTime.tryParse(nextAttemptAtRaw)?.toUtc();
      return nextAttemptAt == null || !nextAttemptAt.isAfter(now);
    }).toList();
    if (pending.isEmpty) return const SyncResult();

    var synced = 0;
    var rejected = 0;
    var retryable = 0;

    Future<void> markSynced(OutboxData entry) async {
      await _outboxDao.markOutboxSynced(entry.id, DateTime.now().toUtc());
      await _clearRetrySchedule(entry.id);
      await _syncStateDao.deleteSyncState('last_error');
      synced++;
    }

    Future<void> markRetry(OutboxData entry, String error) async {
      await _outboxDao.incrementAttempts(entry.id, error);
      await _scheduleRetry(entry, error);
      retryable++;
    }

    Future<void> markRejected(OutboxData entry, String error) async {
      await _outboxDao.markOutboxRejected(entry.id, error);
      await _clearRetrySchedule(entry.id);
      await _syncStateDao.setSyncState('last_error', jsonEncode(error));
      rejected++;
    }

    // If a session event and its checkpoint/complete events are both pending,
    // create only one remote session for the local ID.
    final dutyIdMap = await _readIdMap('duty_id_map');
    final patrolIdMap = await _readIdMap('patrol_id_map');

    for (final entry in pending) {
      final type = entry.eventType;

      if (_supportedDutyStartEvents.contains(type)) {
        final payload = _tryPayload(entry);
        if (payload == null) {
          await markRejected(entry, 'INVALID_EVENT_JSON');
          continue;
        }

        final localDutyId = _string(payload['duty_session_id']) ??
            _string(payload['id']) ??
            _string(payload['local_duty_session_id']);
        if (localDutyId == null) {
          await markRejected(entry, 'MISSING_DUTY_SESSION_ID');
          continue;
        }

        if (dutyIdMap.containsKey(localDutyId)) {
          await markSynced(entry);
          continue;
        }

        final assignmentId = _string(payload['assignment_id']);
        if (assignmentId == null) {
          await markRejected(entry, 'MISSING_ASSIGNMENT_ID');
          continue;
        }

        try {
          final serverDutyId = await _remoteDataSource.startDutySession(
            assignmentId: assignmentId,
            checkInDeviceAt: _dateTime(
              payload['check_in_device_at'] ?? payload['check_in_at'],
            ),
          );
          dutyIdMap[localDutyId] = serverDutyId;
          await _writeIdMap('duty_id_map', dutyIdMap);
          await markSynced(entry);
        } catch (e) {
          await markRetry(entry, _errorMessage('DUTY_START_FAILED', e));
        }
        continue;
      }

      if (_supportedPatrolStartEvents.contains(type)) {
        final payload = _tryPayload(entry);
        if (payload == null) {
          await markRejected(entry, 'INVALID_EVENT_JSON');
          continue;
        }

        final localPatrolId = _string(payload['patrol_session_id']) ??
            _string(payload['id']);
        if (localPatrolId == null) {
          await markRejected(entry, 'MISSING_PATROL_SESSION_ID');
          continue;
        }

        if (patrolIdMap.containsKey(localPatrolId)) {
          await markSynced(entry);
          continue;
        }

        final localDutyId = _string(payload['duty_session_id']);
        final serverDutyId = localDutyId == null ? null : dutyIdMap[localDutyId];
        if (serverDutyId == null) {
          await markRetry(entry, 'MISSING_DUTY_SESSION_ID_MAPPING');
          continue;
        }

        try {
          final serverPatrolId = await _remoteDataSource.startPatrolSession(
            dutySessionId: serverDutyId,
            routeId: _string(payload['route_id']),
            startedAtDevice: _dateTime(
              payload['started_at_device'] ??
                  payload['started_at'] ??
                  payload['scanned_at'],
            ),
          );
          patrolIdMap[localPatrolId] = serverPatrolId;
          await _writeIdMap('patrol_id_map', patrolIdMap);
          await markSynced(entry);
        } catch (e) {
          await markRetry(entry, _errorMessage('PATROL_START_FAILED', e));
        }
        continue;
      }

      if (_supportedCheckpointEvents.contains(type)) {
        final payload = _tryPayload(entry);
        if (payload == null) {
          await markRejected(entry, 'INVALID_EVENT_JSON');
          continue;
        }

        final localPatrolId = _string(payload['patrol_session_id']) ??
            _string(payload['patrolSessionId']);
        final checkpointId = _string(payload['checkpoint_id']) ??
            _string(payload['checkpointId']);
        final serverPatrolId = localPatrolId == null
            ? null
            : (patrolIdMap[localPatrolId] ?? localPatrolId);

        if (serverPatrolId == null || checkpointId == null) {
          await markRetry(entry, 'MISSING_PATROL_SESSION_OR_CHECKPOINT_ID');
          continue;
        }

        if (localPatrolId != null && patrolIdMap[localPatrolId] == null) {
          await markRetry(entry, 'MISSING_PATROL_SESSION_ID_MAPPING');
          continue;
        }

        try {
          final scannedAt = _dateTime(
                payload['scanned_at'] ??
                    payload['occurred_at_device'] ??
                    payload['occurred_at'],
              ) ??
              entry.createdAt;
          final gps = _checkpointGps(payload);

          final event = <String, dynamic>{
            'event_id': entry.idempotencyKey,
            'event_type': 'patrol.checkpoint_scanned',
            'schema_version': 1,
            'local_sequence': await _localSequenceFor(entry.idempotencyKey),
            'occurred_at': scannedAt.toIso8601String(),
            'recorded_at_device': scannedAt.toIso8601String(),
            'device_timezone': payload['device_timezone'],
            'context': {
              'patrol_session_id': serverPatrolId,
              'checkpoint_id': checkpointId,
            },
            'data': {
              'checkpoint_id': checkpointId,
              if (gps != null) 'gps': gps,
            },
          };

          final deviceId = await _deviceId();
          if (deviceId == null || deviceId.isEmpty) {
            await markRetry(entry, 'DEVICE_ID_MISSING');
            continue;
          }

          final response = await _remoteDataSource.pushEvents(
            [event],
            syncBatchId: _uuid.v7(),
            deviceId: deviceId,
          );

          Map<String, dynamic>? serverResult;
          for (final item in response.results) {
            if (item['event_id']?.toString() == entry.idempotencyKey) {
              serverResult = item;
              break;
            }
          }

          if (serverResult == null) {
            await markRetry(entry, 'NO_SERVER_RESULT');
            continue;
          }

          final status = serverResult['status']?.toString() ?? '';
          final errorCode = serverResult['error_code']?.toString();
          final retryableFlag = serverResult['retryable'] == true;

          if (status == 'accepted' || status == 'duplicate') {
            await markSynced(entry);
          } else if (status == 'rejected') {
            await markRejected(entry, errorCode ?? 'REJECTED');
          } else if (status == 'retryable_error' || retryableFlag) {
            await markRetry(entry, errorCode ?? status.toUpperCase());
          } else {
            await markRetry(entry, errorCode ?? 'UNKNOWN_SERVER_RESULT');
          }
        } catch (e) {
          await markRetry(entry, _errorMessage('CHECKPOINT_SYNC_FAILED', e));
        }
        continue;
      }

      if (_supportedPatrolCompleteEvents.contains(type)) {
        final payload = _tryPayload(entry);
        if (payload == null) {
          await markRejected(entry, 'INVALID_EVENT_JSON');
          continue;
        }

        final localPatrolId = _string(payload['patrol_session_id']) ??
            _string(payload['id']);
        final serverPatrolId = localPatrolId == null
            ? null
            : patrolIdMap[localPatrolId];
        if (serverPatrolId == null) {
          await markRetry(entry, 'MISSING_PATROL_SESSION_ID_MAPPING');
          continue;
        }

        try {
          await _remoteDataSource.completePatrolSession(
            patrolSessionId: serverPatrolId,
            completedAtDevice: _dateTime(
              payload['completed_at_device'] ??
                  payload['completed_at'] ??
                  payload['check_out_device_at'],
            ),
          );
          await markSynced(entry);
        } catch (e) {
          await markRetry(entry, _errorMessage('PATROL_COMPLETE_FAILED', e));
        }
        continue;
      }

      if (_supportedDutyEndEvents.contains(type)) {
        final payload = _tryPayload(entry);
        if (payload == null) {
          await markRejected(entry, 'INVALID_EVENT_JSON');
          continue;
        }

        final localDutyId = _string(payload['duty_session_id']) ??
            _string(payload['id']);
        final serverDutyId = localDutyId == null ? null : dutyIdMap[localDutyId];
        if (serverDutyId == null) {
          await markRetry(entry, 'MISSING_DUTY_SESSION_ID_MAPPING');
          continue;
        }

        try {
          await _remoteDataSource.endDutySession(
            dutySessionId: serverDutyId,
            checkOutDeviceAt: _dateTime(
              payload['check_out_device_at'] ??
                  payload['check_out_at'] ??
                  payload['checkout_at'],
            ),
          );
          await markSynced(entry);
        } catch (e) {
          await markRetry(entry, _errorMessage('DUTY_END_FAILED', e));
        }
        continue;
      }

      if (_supportedIncidentCreateEvents.contains(type)) {
        final payload = _tryPayload(entry);
        if (payload == null) {
          await markRejected(entry, 'INVALID_EVENT_JSON');
          continue;
        }

        final localIncidentId = _string(payload['incident_id']);
        if (localIncidentId == null) {
          await markRejected(entry, 'MISSING_INCIDENT_ID');
          continue;
        }

        final incidentIdMap = await _readIdMap('incident_id_map');
        if (incidentIdMap.containsKey(localIncidentId)) {
          // Sudah pernah terpetakan ke server; hindari duplikat create.
          await markSynced(entry);
          continue;
        }

        final coordinator = _mediaUploadCoordinator;
        final mediaIds = <String>[];
        if (coordinator != null) {
          await coordinator.processUploadsForOutbox(entry.id);
          final uploads = await coordinator.uploadsForOutbox(entry.id);
          final unfinished =
              uploads.where((u) => u.status != 'completed').toList();
          if (unfinished.isNotEmpty) {
            // Foto belum semua terunggah (pending/failed): tahan create.
            await markRetry(entry, 'INCIDENT_MEDIA_PENDING');
            continue;
          }
          mediaIds.addAll(uploads.map((u) => u.mediaAssetId));
        }

        try {
          final serverIncidentId =
              await _remoteDataSource.createIncident(payload, mediaIds);
          incidentIdMap[localIncidentId] = serverIncidentId;
          await _writeIdMap('incident_id_map', incidentIdMap);
          await markSynced(entry);
        } catch (e) {
          final status = e is DioException ? e.response?.statusCode : null;
          if (status != null && status >= 400 && status < 500 && status != 401) {
            // 4xx final (mis. validasi payload): jangan retry selamanya.
            await markRejected(entry, 'INCIDENT_CREATE: HTTP_$status');
          } else {
            await markRetry(entry, _errorMessage('INCIDENT_CREATE_FAILED', e));
          }
        }
        continue;
      }

      if (_supportedIncidentAckEvents.contains(type)) {
        final payload = _tryPayload(entry);
        if (payload == null) {
          await markRejected(entry, 'INVALID_EVENT_JSON');
          continue;
        }

        final localIncidentId = _string(payload['incident_id']);
        if (localIncidentId == null) {
          await markRejected(entry, 'MISSING_INCIDENT_ID');
          continue;
        }

        final incidentIdMap = await _readIdMap('incident_id_map');
        String? serverIncidentId = incidentIdMap[localIncidentId];
        if (serverIncidentId == null) {
          // Insiden server-side (dari inbox urgent) sudah punya ID server
          // bila receivedAtServer terisi; pakai ID lokal sebagai ID server.
          final row = await _incidentsDao?.getIncident(localIncidentId);
          if (row?.receivedAtServer != null) {
            serverIncidentId = localIncidentId;
          }
        }
        if (serverIncidentId == null) {
          // Belum ada create yang terpetakan; tunggu create-nya lebih dulu.
          await markRetry(entry, 'WAITING_INCIDENT_CREATE');
          continue;
        }

        try {
          await _remoteDataSource.acknowledgeIncident(
            serverIncidentId,
            note: _string(payload['note']),
          );
          await markSynced(entry);
        } catch (e) {
          final status = e is DioException ? e.response?.statusCode : null;
          if (status != null && status >= 400 && status < 500 && status != 401) {
            // 4xx final (mis. NOT_A_RECIPIENT): jangan retry selamanya.
            await markRejected(entry, 'INCIDENT_ACKNOWLEDGE: HTTP_$status');
          } else {
            await markRetry(
              entry,
              _errorMessage('INCIDENT_ACKNOWLEDGE_FAILED', e),
            );
          }
        }
        continue;
      }

      if (_supportedIncidentBroadcastEvents.contains(type)) {
        // Sebaran urgent ditangani server saat create; outbox hanya drain.
        await markSynced(entry);
        continue;
      }

      if (_supportedFaceVerificationEvents.contains(type)) {
        final payload = _tryPayload(entry);
        if (payload == null) {
          await markRejected(entry, 'INVALID_EVENT_JSON');
          continue;
        }

        try {
          await _remoteDataSource.recordFaceVerification(payload);
          await markSynced(entry);
        } catch (e) {
          final status = e is DioException ? e.response?.statusCode : null;
          if (status != null && status >= 400 && status < 500 && status != 401) {
            // 4xx final (mis. validasi payload/skor): jangan retry selamanya.
            await markRejected(entry, 'FACE_VERIFY: HTTP_$status');
          } else {
            await markRetry(entry, _errorMessage('FACE_VERIFY_FAILED', e));
          }
        }
        continue;
      }

      await markRejected(entry, 'UNSUPPORTED_EVENT_TYPE');
    }

    return SyncResult(
      total: pending.length,
      synced: synced,
      rejected: rejected,
      retryable: retryable,
    );
  }

  Future<String?> _deviceId() async {
    return _deviceIdProvider();
  }

  Future<void> _scheduleRetry(OutboxData entry, String error) async {
    final schedule = await _readRetrySchedule();
    final attemptNumber = entry.attempts + 1;
    final backoffSteps = (attemptNumber - 1).clamp(0, 6).toInt();
    final backoffSeconds = (60 * (1 << backoffSteps)).clamp(60, 30 * 60);
    final nextAttemptAt = DateTime.now().toUtc().add(
          Duration(seconds: backoffSeconds),
        );

    schedule[entry.id] = {
      'attempts': attemptNumber,
      'error': error,
      'next_attempt_at': nextAttemptAt.toIso8601String(),
      'last_attempt_at': DateTime.now().toUtc().toIso8601String(),
    };
    await _syncStateDao.setSyncState('retry_schedule', jsonEncode(schedule));
    await _syncStateDao.setSyncState('last_error', jsonEncode(error));
  }

  Future<Map<String, Map<String, dynamic>>> _readRetrySchedule() async {
    final raw = await _syncStateDao.getSyncState('retry_schedule');
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return decoded.map((key, value) {
        if (value is Map) {
          return MapEntry(key.toString(), Map<String, dynamic>.from(value));
        }
        return MapEntry(key.toString(), <String, dynamic>{});
      });
    } on FormatException {
      return {};
    }
  }

  Future<void> _clearRetrySchedule(String eventId) async {
    final schedule = await _readRetrySchedule();
    final removed = schedule.remove(eventId);
    if (removed == null) return;
    await _syncStateDao.setSyncState('retry_schedule', jsonEncode(schedule));
  }

  Future<int> _localSequenceFor(String eventId) async {
    final rawSequences = await _syncStateDao.getSyncState('local_sequence_map');
    Map<String, dynamic> sequences = {};
    if (rawSequences != null && rawSequences.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawSequences);
        if (decoded is Map) sequences = Map<String, dynamic>.from(decoded);
      } on FormatException {
        sequences = {};
      }
    }

    final existing = sequences[eventId];
    if (existing is num && existing.toInt() > 0) return existing.toInt();

    var current = await _readInt('local_sequence');
    current += 1;
    sequences[eventId] = current;
    await _syncStateDao.setSyncState('local_sequence', jsonEncode(current));
    await _syncStateDao.setSyncState('local_sequence_map', jsonEncode(sequences));
    return current;
  }

  Future<int> _readInt(String key) async {
    final raw = await _syncStateDao.getSyncState(key);
    if (raw == null || raw.isEmpty) return 0;
    try {
      final decoded = jsonDecode(raw);
      return decoded is num ? decoded.toInt() : int.tryParse(raw) ?? 0;
    } on FormatException {
      return int.tryParse(raw) ?? 0;
    }
  }

  Future<Map<String, String>> _readIdMap(String key) async {
    final raw = await _syncStateDao.getSyncState(key);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return decoded.map(
        (key, value) => MapEntry(key.toString(), value.toString()),
      );
    } on FormatException {
      return {};
    }
  }

  Future<void> _writeIdMap(String key, Map<String, String> value) async {
    await _syncStateDao.setSyncState(key, jsonEncode(value));
  }

  static Map<String, dynamic>? _tryPayload(OutboxData entry) {
    try {
      final decoded = jsonDecode(entry.payloadJson);
      if (decoded is! Map) return null;
      return Map<String, dynamic>.from(decoded);
    } on FormatException {
      return null;
    }
  }

  static String? _string(dynamic value) {
    if (value == null) return null;
    final text = value.toString();
    return text.isEmpty ? null : text;
  }

  static DateTime? _dateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value.toUtc();
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value)?.toUtc();
  }

  static Map<String, dynamic>? _checkpointGps(Map<String, dynamic> payload) {
    final nested = payload['gps'];
    if (nested is Map) {
      final gps = Map<String, dynamic>.from(nested);
      return {
        'latitude': gps['latitude'] ?? gps['gps_latitude'],
        'longitude': gps['longitude'] ?? gps['gps_longitude'],
        'accuracy_meters':
            gps['accuracy_meters'] ?? gps['accuracy'] ?? gps['gps_accuracy_m'],
      }..removeWhere((_, value) => value == null);
    }

    final latitude = payload['gps_latitude'] ?? payload['latitude'];
    final longitude = payload['gps_longitude'] ?? payload['longitude'];
    final accuracy = payload['gps_accuracy_m'] ??
        payload['gps_accuracy_meters'] ??
        payload['accuracy_meters'];

    if (latitude == null && longitude == null && accuracy == null) return null;
    return {
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (accuracy != null) 'accuracy_meters': accuracy,
    };
  }

  static String _errorMessage(String prefix, Object error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      final responseData = error.response?.data;
      String? serverMessage;
      if (responseData is Map) {
        serverMessage = responseData['message']?.toString() ??
            responseData['code']?.toString() ??
            responseData['error_code']?.toString();
      }
      return [
        prefix,
        if (status != null) 'HTTP_$status',
        ?serverMessage,
        error.message,
      ].where((part) => part != null && part.isNotEmpty).join(': ');
    }
    return '$prefix: $error';
  }
}
