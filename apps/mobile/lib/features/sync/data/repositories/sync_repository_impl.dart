import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/core/database/dao/duty_sessions_dao.dart';
import 'package:secpat_mobile/core/database/dao/incidents_dao.dart';
import 'package:secpat_mobile/core/database/dao/schedules_dao.dart';
import 'package:secpat_mobile/core/database/dao/outbox_dao.dart';
import 'package:secpat_mobile/core/database/dao/patrol_findings_dao.dart';
import 'package:secpat_mobile/core/database/dao/sync_state_dao.dart';
import 'package:secpat_mobile/core/network/friendly_error.dart';
import 'package:uuid/uuid.dart';

import '../datasources/sync_remote_datasource.dart';
import '../../domain/repositories/sync_repository.dart';
import '../../domain/sync_retry_policy.dart';
import 'media_upload_coordinator.dart';
import 'sync_pull_coordinator.dart';

typedef SyncDeviceIdProvider = Future<String?> Function();
typedef UrgentIncidentPuller = Future<void> Function();
typedef IncidentPuller = Future<void> Function();

class SyncRepositoryImpl implements SyncRepository {
  static const _supportedCheckpointEvents = {
    'patrol.checkpoint',
    'patrol.checkpoint_scanned',
  };
  static const _supportedPatrolStartEvents = {'patrol.start', 'patrol.started'};
  static const _supportedChecklistEvents = {'patrol.checklist'};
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
  static const _supportedFindingCreateEvents = {'patrol.finding_created'};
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
  final IncidentPuller? _incidentPuller;
  final IncidentsDao? _incidentsDao;
  final PatrolFindingsDao? _patrolFindingsDao;
  final DutySessionsDao? _dutySessionsDao;
  final AssignmentsDao? _assignmentsDao;
  final Future<void> Function()? _presenceHeartbeat;
  final Uuid _uuid;

  bool _pushing = false;
  bool _pulling = false;
  bool _syncRequestedAgain = false;
  bool _pullRequestedAgain = false;

  SyncRepositoryImpl({
    required OutboxDao outboxDao,
    required SyncStateDao syncStateDao,
    required SyncRemoteDataSource remoteDataSource,
    required SyncDeviceIdProvider deviceIdProvider,
    SyncPullCoordinator? pullCoordinator,
    MediaUploadCoordinator? mediaUploadCoordinator,
    UrgentIncidentPuller? urgentIncidentPuller,
    IncidentPuller? incidentPuller,
    IncidentsDao? incidentsDao,
    PatrolFindingsDao? patrolFindingsDao,
    DutySessionsDao? dutySessionsDao,
    AssignmentsDao? assignmentsDao,
    Future<void> Function()? presenceHeartbeat,
    Uuid uuid = const Uuid(),
  })  : _outboxDao = outboxDao,
        _syncStateDao = syncStateDao,
        _remoteDataSource = remoteDataSource,
        _deviceIdProvider = deviceIdProvider,
        _pullCoordinator = pullCoordinator,
        _mediaUploadCoordinator = mediaUploadCoordinator,
        _urgentIncidentPuller = urgentIncidentPuller,
        _incidentPuller = incidentPuller,
        _incidentsDao = incidentsDao,
        _patrolFindingsDao = patrolFindingsDao,
        _dutySessionsDao = dutySessionsDao,
        _assignmentsDao = assignmentsDao,
        _presenceHeartbeat = presenceHeartbeat,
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
  Future<int> getRejectedCount() async {
    return (await _outboxDao.getRejectedOutbox()).length;
  }

  @override
  Future<void> clearRetrySchedule() async {
    await _syncStateDao.deleteSyncState('retry_schedule');
  }

  @override
  Future<SyncResult> syncAll() async {
    final results = await Future.wait([syncPush(), syncPull()]);
    return mergeSyncResults(results[0], results[1]);
  }

  @override
  Future<SyncResult> syncPush() async {
    if (_pushing) {
      _syncRequestedAgain = true;
      return const SyncResult(alreadyRunning: true);
    }

    _pushing = true;
    try {
      var aggregate = const SyncResult();
      do {
        // A request that arrived during the run is honored once more instead
        // of being dropped.
        _syncRequestedAgain = false;
        final cycle = await _syncAllOnce();
        aggregate = SyncResult(
          total: aggregate.total + cycle.total,
          synced: aggregate.synced + cycle.synced,
          rejected: aggregate.rejected + cycle.rejected,
          retryable: aggregate.retryable + cycle.retryable,
        );

        // Media needs the id mappings written by the push above.
        await _processMediaUploads();
      } while (_syncRequestedAgain);

      return aggregate;
    } finally {
      _pushing = false;
    }
  }

  @override
  Future<SyncResult> syncPull() async {
    if (_pulling) {
      // A pull that just started may not include changes committed after it
      // began; run one more cycle instead of dropping the request.
      _pullRequestedAgain = true;
      return const SyncResult(alreadyRunning: true);
    }

    _pulling = true;
    try {
      SyncResult result;
      do {
        _pullRequestedAgain = false;
        result = await _syncPullOnce();
      } while (_pullRequestedAgain);

      return result;
    } finally {
      _pulling = false;
    }
  }

  Future<SyncResult> _syncPullOnce() async {
    final pullCoordinator = _pullCoordinator;
    if (pullCoordinator != null) {
      try {
        await pullCoordinator.syncPull(
          recoverFromExpiredCursor: () => pullCoordinator.recoverFromExpiredCursor(),
        );
      } catch (e) {
        // Push may have succeeded, but the phone must never report a green
        // sync when new server data could not be pulled.
        return SyncResult(pullFailed: true, pullError: friendlyErrorMessage(e));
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

    // Semua laporan insiden ikut ditarik agar daftar dan peta lokal lengkap.
    final incidentPuller = _incidentPuller;
    if (incidentPuller != null) {
      try {
        await incidentPuller();
      } catch (e) {
        // Incident pull failures don't fail the sync
      }
    }

    return const SyncResult();
  }

  Future<void> _processMediaUploads() async {
    if (_mediaUploadCoordinator == null) return;

    try {
      await _mediaUploadCoordinator.processPendingUploads(limit: 20);
    } catch (e) {
      // Media upload failures don't fail the sync
    }
  }

  Future<SyncResult> _syncAllOnce() async {
    // Keep the on-duty heartbeat fresh before pushing, so a check-in queued in
    // this run is not refused as GUARD_NOT_ON_DUTY.
    try {
      await _presenceHeartbeat?.call();
    } catch (_) {
      // Presence must never block the outbox.
    }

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
    debugPrint('[sync] pending=${allPending.length} ready=${pending.length}');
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
      debugPrint('[sync] retry ${entry.eventType} ${entry.id}: $error');
      await _outboxDao.incrementAttempts(entry.id, error);
      await _scheduleRetry(entry, error);
      retryable++;
    }

    Future<void> markRejected(OutboxData entry, String error, {String? code}) async {
      debugPrint('[sync] rejected ${entry.eventType} ${entry.id}: $error');
      await _outboxDao.markOutboxRejected(entry.id, error, errorCode: code);
      await _clearRetrySchedule(entry.id);
      await _syncStateDao.setSyncState('last_error', jsonEncode(error));
      rejected++;
    }

    // If a session event and its checkpoint/complete events are both pending,
    // create only one remote session for the local ID.
    final dutyIdMap = await _readIdMap('duty_id_map');
    final patrolIdMap = await _readIdMap('patrol_id_map');
    final eventIdMap = await _readIdMap('patrol_event_id_map');

    // Checkpoint and checklist events are batched: one HTTP request per chunk
    // instead of one per event. The batch is flushed before any event that
    // depends on it (start/complete/incident) and at the end of the run.
    final batched = <_BatchedPush>[];

    Future<void> flushBatch() async {
      if (batched.isEmpty) return;
      final chunk = List<_BatchedPush>.of(batched);
      batched.clear();

      final deviceId = await _deviceId();
      if (deviceId == null || deviceId.isEmpty) {
        for (final item in chunk) {
          await markRetry(item.entry, 'DEVICE_ID_MISSING');
        }
        return;
      }

      try {
        final response = await _remoteDataSource.pushEvents(
          chunk.map((item) => item.event).toList(),
          syncBatchId: _uuid.v7(),
          deviceId: deviceId,
        );

        final byEventId = <String, Map<String, dynamic>>{};
        for (final item in response.results) {
          final id = item['event_id']?.toString();
          if (id != null) byEventId[id] = item;
        }

        var eventMapChanged = false;
        for (final item in chunk) {
          final serverResult = byEventId[item.entry.idempotencyKey];
          if (serverResult == null) {
            await markRetry(item.entry, 'NO_SERVER_RESULT');
            continue;
          }

          final status = serverResult['status']?.toString() ?? '';
          final errorCode = serverResult['error_code']?.toString();
          final retryableFlag = serverResult['retryable'] == true;

          if (status == 'accepted' || status == 'duplicate') {
            final serverEventId = serverResult['server_event_id']?.toString();
            if (serverEventId != null &&
                serverEventId.isNotEmpty &&
                item.localEventId != null) {
              eventIdMap[item.localEventId!] = serverEventId;
              eventMapChanged = true;
            }
            await markSynced(item.entry);
            if (item.entry.eventType == 'patrol.checklist') {
              await _markChecklistFindingsSynced(item.entry);
            }
          } else if (status == 'rejected') {
            await markRejected(item.entry, errorCode ?? 'REJECTED', code: errorCode);
          } else if (status == 'retryable_error' || retryableFlag) {
            await markRetry(item.entry, errorCode ?? status.toUpperCase());
          } else {
            await markRetry(item.entry, errorCode ?? 'UNKNOWN_SERVER_RESULT');
          }
        }

        if (eventMapChanged) {
          await _writeIdMap('patrol_event_id_map', eventIdMap);
        }
      } catch (e) {
        for (final item in chunk) {
          await markRetry(item.entry, _errorMessage('BATCH_SYNC_FAILED', e));
        }
      }
    }

    for (final entry in pending) {
      final type = entry.eventType;

      if (!_supportedCheckpointEvents.contains(type) &&
          !_supportedChecklistEvents.contains(type)) {
        await flushBatch();
      }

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
          await _dutySessionsDao?.markServerConfirmed(localDutyId, DateTime.now().toUtc());
          await markSynced(entry);
        } catch (e) {
          final message = _errorMessage('DUTY_START_FAILED', e);
          if (_apiErrorCode(e) == 'ASSIGNMENT_ALREADY_COMPLETED') {
            // The server already has a finished duty for this assignment.
            // Close the local copies instead of leaving a task that can never
            // start again and a persistent rejected sync entry.
            await _dutySessionsDao?.checkOutDutySession(localDutyId, DateTime.now().toUtc());
            await _assignmentsDao?.markCompleted(assignmentId);
            await markSynced(entry);
            continue;
          }
          // A 4xx (e.g. the guard already has an active session) cannot fix
          // itself by retrying the same payload.
          if (isRetryableSyncError(e)) {
            await markRetry(entry, message);
          } else {
            await _dutySessionsDao?.markRejected(localDutyId);
            await markRejected(entry, message);
          }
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
          final rawChallenges = payload['selfie_challenges'];
          final selfieChallenges = rawChallenges is List
              ? rawChallenges.map((e) => e.toString()).toList()
              : null;

          final serverPatrolId = await _remoteDataSource.startPatrolSession(
            dutySessionId: serverDutyId,
            routeId: _string(payload['route_id']),
            selfieChallenges: selfieChallenges,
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
          if (await _hasRejectedDependency(localPatrolId)) {
            await markRejected(entry, 'DEPENDENCY_REJECTED');
            continue;
          }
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
              if (payload['dwell_seconds'] != null)
                'dwell_seconds': payload['dwell_seconds'],
              if (payload['photo_status'] != null)
                'photo_status': payload['photo_status'],
              if (payload['photo_unavailable_reason'] != null)
                'photo_unavailable_reason': payload['photo_unavailable_reason'],
              if (payload['selfie_status'] != null)
                'selfie_status': payload['selfie_status'],
              if (payload['selfie_unavailable_reason'] != null)
                'selfie_unavailable_reason': payload['selfie_unavailable_reason'],
            },
          };

          batched.add(_BatchedPush(
            entry: entry,
            event: event,
            localEventId: _string(payload['patrol_event_id']) ??
                _string(payload['patrolEventId']),
          ));
          if (batched.length >= 100) await flushBatch();
        } catch (e) {
          await markRetry(entry, _errorMessage('CHECKPOINT_SYNC_FAILED', e));
        }
        continue;
      }

      if (_supportedChecklistEvents.contains(type)) {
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
            : patrolIdMap[localPatrolId];

        if (serverPatrolId == null || checkpointId == null) {
          await markRetry(entry, 'MISSING_PATROL_SESSION_OR_CHECKPOINT_ID');
          continue;
        }

        final results = payload['results'];
        if (results is! List || results.isEmpty) {
          await markRejected(entry, 'MISSING_CHECKLIST_RESULTS');
          continue;
        }

        if (localPatrolId != null && patrolIdMap[localPatrolId] == null) {
          if (await _hasRejectedDependency(localPatrolId)) {
            await markRejected(entry, 'DEPENDENCY_REJECTED');
            continue;
          }
          await markRetry(entry, 'MISSING_PATROL_SESSION_ID_MAPPING');
          continue;
        }

        // Checklist findings may carry media referenced by the event. The
        // server rejects media it has not stored yet, and that rejection is
        // final, so upload first and hold the event while any upload is open.
        final checklistCoordinator = _mediaUploadCoordinator;
        if (checklistCoordinator != null) {
          await checklistCoordinator.processUploadsForOutbox(entry.id);
          final uploads =
              await checklistCoordinator.uploadsForOutbox(entry.id);
          final unfinished =
              uploads.where((u) => u.status != 'completed').toList();
          if (unfinished.isNotEmpty) {
            await markRetry(entry, 'CHECKLIST_MEDIA_PENDING');
            continue;
          }
        }

        try {
          final checkedAt = _dateTime(
                payload['checked_at'] ??
                    payload['occurred_at_device'] ??
                    payload['occurred_at'],
              ) ??
              entry.createdAt;

          final event = <String, dynamic>{
            'event_id': entry.idempotencyKey,
            'event_type': 'checklist.submitted',
            'schema_version': 1,
            'local_sequence': await _localSequenceFor(entry.idempotencyKey),
            'occurred_at': checkedAt.toIso8601String(),
            'recorded_at_device': checkedAt.toIso8601String(),
            'device_timezone': payload['device_timezone'],
            'context': {
              'patrol_session_id': serverPatrolId,
              'checkpoint_id': checkpointId,
            },
            'data': {
              'results': results,
            },
          };

          batched.add(_BatchedPush(entry: entry, event: event));
          if (batched.length >= 100) await flushBatch();
        } catch (e) {
          await markRetry(entry, _errorMessage('CHECKLIST_SYNC_FAILED', e));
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
          // Evidence media must be uploaded before completion is pushed, or
          // the server's evidence gate rejects it until a later retry.
          if (_mediaUploadCoordinator != null) {
            try {
              await _mediaUploadCoordinator.processPendingUploads(limit: 20);
            } catch (_) {
              // Upload failures leave completion retryable.
            }
          }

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
          final message = _errorMessage('PATROL_COMPLETE_FAILED', e);
          // 422 means the server's evidence gate refused it; retrying the same
          // payload forever cannot succeed, so surface it as rejected.
          if (isRetryableSyncError(e)) {
            await markRetry(entry, message);
          } else {
            await markRejected(entry, message);
          }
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
          // Wait only while the matching start event may still deliver a
          // mapping; otherwise this checkout can never succeed.
          final startPending = localDutyId != null &&
              await _outboxDao.hasPendingEventFor(
                _supportedDutyStartEvents,
                localDutyId,
              );
          if (startPending) {
            await markRetry(entry, 'MISSING_DUTY_SESSION_ID_MAPPING');
          } else {
            await markRejected(entry, 'MISSING_DUTY_SESSION_ID_MAPPING');
          }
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
          final message = _errorMessage('DUTY_END_FAILED', e);
          if (isRetryableSyncError(e)) {
            await markRetry(entry, message);
          } else {
            await markRejected(entry, message);
          }
        }
        continue;
      }

      if (_supportedFindingCreateEvents.contains(type)) {
        final payload = _tryPayload(entry);
        if (payload == null) {
          await markRejected(entry, 'INVALID_EVENT_JSON');
          continue;
        }

        final localFindingId = _string(payload['finding_id']);
        if (localFindingId == null) {
          await markRejected(entry, 'MISSING_FINDING_ID');
          continue;
        }

        final findingIdMap = await _readIdMap('patrol_finding_id_map');
        if (findingIdMap.containsKey(localFindingId)) {
          await markSynced(entry);
          continue;
        }

        final localPatrolId = _string(payload['patrol_session_id']);
        final serverPatrolId =
            localPatrolId == null ? null : patrolIdMap[localPatrolId];
        if (serverPatrolId == null) {
          await markRetry(entry, 'MISSING_PATROL_SESSION_ID_MAPPING');
          continue;
        }

        final coordinator = _mediaUploadCoordinator;
        if (coordinator != null) {
          await coordinator.processUploadsForOutbox(entry.id);
          final uploads = await coordinator.uploadsForOutbox(entry.id);
          final unfinished =
              uploads.where((u) => u.status != 'completed').toList();
          if (unfinished.isNotEmpty) {
            await markRetry(entry, 'FINDING_MEDIA_PENDING');
            continue;
          }
        }

        try {
          final body = <String, dynamic>{
            for (final key in const [
              'finding_id',
              'checkpoint_id',
              'note',
              'urgency',
              'handling_status',
              'resolution_note',
              'occurred_at_device',
              'latitude',
              'longitude',
              'gps_accuracy_m',
              'photo_media_ids',
              'resolution_photo_media_ids',
            ])
              if (payload[key] != null) key: payload[key],
          };
          final result = await _remoteDataSource.createPatrolFinding(
            patrolSessionId: serverPatrolId,
            payload: body,
          );
          final serverFindingId = _string(result['id']);
          if (serverFindingId == null) {
            await markRetry(entry, 'NO_SERVER_FINDING_ID');
            continue;
          }
          findingIdMap[localFindingId] = serverFindingId;
          await _writeIdMap('patrol_finding_id_map', findingIdMap);
          await _patrolFindingsDao?.markSynced(
            localFindingId,
            serverFindingId: serverFindingId,
          );
          await markSynced(entry);
        } catch (e) {
          final status = e is DioException ? e.response?.statusCode : null;
          if (status != null && status >= 400 && status < 500 && status != 401) {
            final reason = 'FINDING_CREATE: HTTP_$status';
            await markRejected(entry, reason);
            await _patrolFindingsDao?.markRejected(localFindingId, reason);
          } else {
            await markRetry(entry, _errorMessage('FINDING_CREATE_FAILED', e));
          }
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
          await _setIncidentAcknowledgement(
            localIncidentId,
            state: 'acknowledged',
          );
        } catch (e) {
          final status = e is DioException ? e.response?.statusCode : null;
          if (status != null && status >= 400 && status < 500 && status != 401) {
            // 4xx final (mis. NOT_A_RECIPIENT): jangan retry selamanya.
            final reason = 'INCIDENT_ACKNOWLEDGE: HTTP_$status';
            await markRejected(entry, reason);
            await _setIncidentAcknowledgement(
              localIncidentId,
              state: 'rejected',
              error: reason,
            );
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

    await flushBatch();

    return SyncResult(
      total: pending.length,
      synced: synced,
      rejected: rejected,
      retryable: retryable,
    );
  }

  /// A checklist event carries its fail findings inline; once the event is
  /// accepted their local history rows are no longer pending.
  Future<void> _markChecklistFindingsSynced(OutboxData entry) async {
    final dao = _patrolFindingsDao;
    if (dao == null) return;
    final payload = _tryPayload(entry);
    final results = payload?['results'];
    if (results is! List) return;
    final ids = <String>[];
    for (final item in results) {
      if (item is Map) {
        final id = _string(item['finding_id']);
        if (id != null) ids.add(id);
      }
    }
    await dao.markSyncedByIds(ids);
  }

  Future<void> _setIncidentAcknowledgement(
    String incidentId, {
    required String state,
    String? error,
  }) async {
    await _incidentsDao?.updateIncident(
      IncidentsCompanion(
        id: Value(incidentId),
        acknowledgementState: Value(state),
        acknowledgementError: Value(error),
      ),
    );
  }

  Future<String?> _deviceId() async {
    return _deviceIdProvider();
  }

  /// A checkpoint/checklist entry whose patrol start was permanently rejected
  /// must not retry forever waiting for an id mapping that will never exist.
  Future<bool> _hasRejectedDependency(String localPatrolId) async {
    final rejected = await _outboxDao.getRejectedOutbox();
    for (final entry in rejected) {
      if (!_supportedPatrolStartEvents.contains(entry.eventType)) continue;
      final payload = _tryPayload(entry);
      final id = payload == null
          ? null
          : (_string(payload['patrol_session_id']) ?? _string(payload['id']));
      if (id == localPatrolId) return true;
    }
    return false;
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

  /// Machine-readable API error code (e.g. ASSIGNMENT_ALREADY_COMPLETED).
  static String? _apiErrorCode(Object error) {
    if (error is! DioException) return null;
    final data = error.response?.data;
    if (data is Map) return data['code']?.toString();
    return null;
  }

  static String _errorMessage(String prefix, Object error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      final responseData = error.response?.data;
      String? serverMessage;
      String? details;
      if (responseData is Map) {
        serverMessage = responseData['message']?.toString() ??
            responseData['code']?.toString() ??
            responseData['error_code']?.toString();
        if (responseData['details'] != null) {
          final raw = jsonEncode(responseData['details']);
          details = raw.length > 240 ? '${raw.substring(0, 240)}…' : raw;
        }
      }
      return [
        prefix,
        if (status != null) 'HTTP_$status',
        ?serverMessage,
        if (details != null) 'detail: $details',
        error.message,
      ].where((part) => part != null && part.isNotEmpty).join(': ');
    }
    return '$prefix: $error';
  }
}

class _BatchedPush {
  final OutboxData entry;
  final Map<String, dynamic> event;
  final String? localEventId;

  const _BatchedPush({
    required this.entry,
    required this.event,
    this.localEventId,
  });
}
