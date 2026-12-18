import 'dart:convert';
import 'package:crypto/crypto.dart';

import 'package:drift/drift.dart';
import 'package:secpat_mobile/core/database/app_database.dart' as db;
import 'package:secpat_mobile/core/database/dao/outbox_dao.dart';
import 'package:secpat_mobile/core/sync/local_sequence_generator.dart';
import 'package:secpat_mobile/features/duty/data/datasources/duty_local_datasource.dart';
import 'package:secpat_mobile/features/duty/data/datasources/duty_remote_datasource.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_assignment.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_session.dart';
import 'package:secpat_mobile/features/duty/domain/repositories/duty_repository.dart';
import 'package:secpat_mobile/features/patrol/data/datasources/patrol_local_datasource.dart';
import 'package:uuid/uuid.dart';

class DutyRepositoryImpl implements DutyRepository {
  final DutyLocalDataSource _localDataSource;
  final DutyRemoteDataSource _remoteDataSource;
  final OutboxDao _outboxDao;
  final LocalSequenceGenerator _sequenceGenerator;
  final PatrolLocalDataSource _patrolLocalDataSource;
  final Future<bool> Function()? _isOnline;
  final Uuid _uuid;

  DutyRepositoryImpl(
    this._localDataSource,
    this._remoteDataSource,
    this._outboxDao,
    this._sequenceGenerator,
    this._patrolLocalDataSource, {
    Future<bool> Function()? isOnline,
  })  : _isOnline = isOnline,
        _uuid = const Uuid();

  @override
  Future<DutySession?> getActiveDutySession(String guardUserId) async {
    return _localDataSource.getActiveDutySession(guardUserId);
  }

  @override
  Future<List<DutyAssignment>> getTodaySchedules(String guardUserId) async {
    return _localDataSource.getTodaySchedules(guardUserId);
  }

  @override
  Future<DutyAssignment?> getAssignment(String assignmentId) async {
    return _localDataSource.getAssignment(assignmentId);
  }

  @override
  Future<DutySession> checkIn({
    required String assignmentId,
    required String guardUserId,
    required String deviceId,
    required DateTime checkInAt,
  }) async {
    if (_isOnline != null && !await _isOnline()) {
      throw Exception('OFFLINE_DUTY_START: Mulai tugas memerlukan koneksi internet');
    }

    // Create local duty session
    final dutySession = DutySession(
      id: _uuid.v7(),
      assignmentId: assignmentId,
      guardUserId: guardUserId,
      deviceId: deviceId,
      status: 'pendingServer',
      checkInDeviceAt: checkInAt,
    );

    await _localDataSource.insertDutySession(dutySession);

    // Add to outbox for sync
    await _addToOutbox('duty.started', {
      'duty_session_id': dutySession.id,
      'assignment_id': assignmentId,
      'guard_user_id': guardUserId,
      'device_id': deviceId,
      'check_in_device_at': checkInAt.toIso8601String(),
    });

    return dutySession;
  }

  @override
  Future<DutySession> checkOut({
    required String dutySessionId,
    required DateTime checkOutAt,
  }) async {
    final existing = await _localDataSource.getDutySession(dutySessionId);
    if (existing == null) {
      throw Exception('Duty session not found: $dutySessionId');
    }

    // Check for active patrol session - reject check-out if patrol is in progress
    final activePatrol = await _patrolLocalDataSource.getActivePatrolSessionForDuty(dutySessionId);
    if (activePatrol != null && activePatrol.status == 'active') {
      throw Exception('PATROL_IN_PROGRESS: Cannot check out while patrol is active');
    }

    final updated = existing.copyWith(
      status: 'completed',
      checkOutDeviceAt: checkOutAt,
    );

    await _localDataSource.updateDutySession(updated);

    // Add to outbox for sync
    await _addToOutbox('duty.end_requested', {
      'duty_session_id': dutySessionId,
      'check_out_device_at': checkOutAt.toIso8601String(),
    });

    return updated;
  }

  @override
  Future<void> saveDutySession(DutySession session) async {
    await _localDataSource.insertDutySession(session);
  }

  @override
  Future<void> syncDutySession(DutySession session) async {
    // Try to sync with server
    try {
      final synced = await _remoteDataSource.syncDutySession(session);
      await _localDataSource.updateDutySession(synced.copyWith(syncedAt: DateTime.now()));
    } catch (e) {
      // If sync fails, add to outbox for retry
      await _addToOutbox('duty.sync', {
        'duty_session_id': session.id,
        'assignment_id': session.assignmentId,
        'guard_user_id': session.guardUserId,
        'device_id': session.deviceId,
        'status': session.status,
        'check_in_server_at': session.checkInServerAt?.toIso8601String(),
        'check_out_server_at': session.checkOutServerAt?.toIso8601String(),
        'check_in_device_at': session.checkInDeviceAt?.toIso8601String(),
        'check_out_device_at': session.checkOutDeviceAt?.toIso8601String(),
      });
      rethrow;
    }
  }

  @override
  Stream<DutySession?> watchActiveDutySession(String guardUserId) {
    return _localDataSource.watchActiveDutySession(guardUserId);
  }

  Future<void> _addToOutbox(
    String eventType,
    Map<String, dynamic> payload, {
    Map<String, dynamic>? additionalFields,
  }) async {
    final idempotencyKey = _uuid.v7();
    final now = DateTime.now().toUtc();
    final localSequence = await _sequenceGenerator.next();
    final recordedAtDevice = now;

    // Add metadata to payload
    final fullPayload = {
      ...payload,
      'idempotency_key': idempotencyKey,
      'local_sequence': localSequence,
      'recorded_at_device': recordedAtDevice.toIso8601String(),
      'device_timezone': now.timeZoneName,
      'schema_version': 1,
      if (additionalFields != null) ...additionalFields,
    };

    final payloadJson = jsonEncode(fullPayload);
    final payloadHash = sha256.convert(utf8.encode(payloadJson)).toString();

    await _outboxDao.insertOutbox(db.OutboxCompanion.insert(
      id: _uuid.v7(),
      eventType: eventType,
      payloadJson: payloadJson,
      idempotencyKey: idempotencyKey,
      status: const Value('pending'),
      attempts: const Value(0),
      createdAt: now,
      localSequence: Value(localSequence),
      payloadHash: Value(payloadHash),
      recordedAtDevice: Value(recordedAtDevice),
      deviceTimezone: Value(now.timeZoneName),
      schemaVersion: const Value(1),
    ));
  }
}