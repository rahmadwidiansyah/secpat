import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matcher/matcher.dart' as matcher;
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/features/sync/data/datasources/sync_remote_datasource.dart';
import 'package:secpat_mobile/features/sync/data/repositories/sync_repository_impl.dart';
import 'package:secpat_mobile/features/sync/domain/usecases/sync_all_usecase.dart';

class _FakeSyncRemoteDataSource implements SyncRemoteDataSource {
  final List<String> calls = [];
  final List<Map<String, dynamic>> pushedBodies = [];
  List<Map<String, dynamic>> pushResults = const [];

  bool failPush = false;
  Object? dutyStartError;

  String startDutyReturns = 'server-duty';
  String startPatrolReturns = 'server-patrol';

  String? endedDutySessionId;
  String? completedPatrolSessionId;
  Map<String, dynamic>? startPatrolBody;
  Map<String, dynamic>? startDutyBody;
  String? completedAtDevice;
  String? checkOutDeviceAt;

  @override
  Future<String> startDutySession({
    required String assignmentId,
    DateTime? checkInDeviceAt,
  }) async {
    calls.add('duty.start');
    startDutyBody = {
      'assignment_id': assignmentId,
      'check_in_device_at': checkInDeviceAt?.toIso8601String(),
    };
    if (dutyStartError != null) throw dutyStartError!;
    return startDutyReturns;
  }

  @override
  Future<void> endDutySession({
    required String dutySessionId,
    DateTime? checkOutDeviceAt,
  }) async {
    calls.add('duty.end');
    endedDutySessionId = dutySessionId;
    this.checkOutDeviceAt = checkOutDeviceAt?.toIso8601String();
  }

  @override
  Future<String> startPatrolSession({
    required String dutySessionId,
    String? routeId,
    List<String>? selfieChallenges,
    DateTime? startedAtDevice,
  }) async {
    calls.add('patrol.start');
    startPatrolBody = {
      'duty_session_id': dutySessionId,
      'route_id': routeId,
      'started_at_device': startedAtDevice?.toIso8601String(),
    };
    return startPatrolReturns;
  }

  @override
  Future<void> completePatrolSession({
    required String patrolSessionId,
    DateTime? completedAtDevice,
  }) async {
    calls.add('patrol.complete');
    completedPatrolSessionId = patrolSessionId;
    this.completedAtDevice = completedAtDevice?.toIso8601String();
  }

  @override
  Future<SyncPushResponse> pushEvents(
    List<Map<String, dynamic>> events, {
    required String syncBatchId,
    required String deviceId,
  }) async {
    calls.add('checkpoint.push');
    pushedBodies.add({
      'sync_batch_id': syncBatchId,
      'device_id': deviceId,
      'events': events,
    });
    if (failPush) {
      throw Exception('network down');
    }
    return SyncPushResponse(
      results: pushResults.isNotEmpty
          ? pushResults
          : events
              .map((event) => {
                    'event_id': event['event_id'],
                    'status': 'accepted',
                    'retryable': false,
                  })
              .toList(),
    );
  }

  @override
  Future<SyncPullResponse> pull({
    required int cursor,
    int limit = 200,
  }) async {
    calls.add('pull');
    return SyncPullResponse(changes: const [], nextCursor: cursor);
  }

  @override
  Future<MediaUploadResult> createMediaUpload({
    required String mediaId,
    required String mediaRole,
    required String mimeType,
    required int sizeBytes,
    required String sha256,
    String? ownerEventId,
    Map<String, dynamic>? gps,
    DateTime? capturedAt,
  }) async {
    calls.add('media.create_upload');
    return MediaUploadResult(mediaId: mediaId, uploadPath: '/api/v1/media/$mediaId/content');
  }

  @override
  Future<void> putMediaContent({
    required String mediaId,
    required String mediaRole,
    required List<int> bytes,
    String? patrolEventId,
    required String sha256,
  }) async {
    calls.add('media.put_content');
  }

  @override
  Future<MediaCompleteResult> completeMediaUpload({required String mediaId}) async {
    calls.add('media.complete');
    return MediaCompleteResult(mediaId: mediaId, serverMediaId: mediaId, status: 'uploaded');
  }

  @override
  Future<String> createIncident(Map<String, dynamic> payload, List<String> mediaIds) async {
    calls.add('incident.create');
    return 'server-incident-1';
  }

  @override
  Future<Map<String, dynamic>> createPatrolFinding({
    required String patrolSessionId,
    required Map<String, dynamic> payload,
  }) async {
    calls.add('finding.create');
    return {'id': 'server-finding-1'};
  }

  @override
  Future<void> acknowledgeIncident(String serverIncidentId, {String? note}) async {
    calls.add('incident.acknowledge');
  }

  @override
  Future<void> recordFaceVerification(Map<String, dynamic> payload) async {
    calls.add('face.record');
  }

  @override
  Future<BootstrapResponse> bootstrap() async {
    return const BootstrapResponse(cursor: 0, syncToken: 'test-token');
  }
}

void main() {
  late AppDatabase database;
  late _FakeSyncRemoteDataSource remote;
  late SyncAllUseCase syncAll;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    database = AppDatabase.forTesting();
    remote = _FakeSyncRemoteDataSource();
    syncAll = SyncAllUseCase(
      SyncRepositoryImpl(
        outboxDao: database.outboxDao,
        syncStateDao: database.syncStateDao,
        remoteDataSource: remote,
        deviceIdProvider: () async => 'server-device-1',
        dutySessionsDao: database.dutySessionsDao,
        assignmentsDao: database.assignmentsDao,
      ),
    );
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> insertOutbox(
    String id,
    String eventType,
    Map<String, dynamic> payload, {
    DateTime? createdAt,
  }) {
    return database.outboxDao.insertOutbox(OutboxCompanion.insert(
      id: id,
      eventType: eventType,
      payloadJson: jsonEncode(payload),
      idempotencyKey: id,
      status: const Value('pending'),
      attempts: const Value(0),
      createdAt: createdAt ?? DateTime.now().toUtc(),
    ));
  }

  DioException httpError(int status) => DioException(
        requestOptions: RequestOptions(path: '/api/v1/duty-sessions/start'),
        response: Response(
          requestOptions: RequestOptions(path: '/api/v1/duty-sessions/start'),
          statusCode: status,
        ),
      );

  DioException httpErrorWithCode(int status, String code) => DioException(
        requestOptions: RequestOptions(path: '/api/v1/duty-sessions/start'),
        response: Response(
          requestOptions: RequestOptions(path: '/api/v1/duty-sessions/start'),
          statusCode: status,
          data: {'code': code, 'message': code},
        ),
      );

  test('409 duty start ditolak, bukan diulang selamanya', () async {
    remote.dutyStartError = httpError(409);
    await insertOutbox('event-duty-start', 'duty.started', {
      'duty_session_id': 'local-duty',
      'assignment_id': 'assignment-1',
    });

    final result = await syncAll();

    expect(result.rejected, 1);
    expect(result.retryable, 0);
    expect(await database.outboxDao.getPendingCount(), 0);
  });

  Future<void> insertPendingDuty(String id) {
    return database.into(database.dutySessions).insert(
          DutySessionsCompanion.insert(
            id: id,
            assignmentId: 'assignment-1',
            guardUserId: 'guard-1',
            deviceId: 'device-1',
            status: 'pendingServer',
            checkInDeviceAt: Value(DateTime.now().toUtc()),
          ),
        );
  }

  test('duty start sukses memetakan sesi dan mengaktifkan duty', () async {
    await insertPendingDuty('local-duty');
    await insertOutbox('event-duty-start', 'duty.started', {
      'duty_session_id': 'local-duty',
      'assignment_id': 'assignment-1',
    });

    await syncAll();

    final row = await database.dutySessionsDao.getDutySession('local-duty');
    expect(row!.status, 'active');
    expect(row.checkInServerAt, matcher.isNotNull);
    expect(
      await database.syncStateDao.getSyncState('duty_id_map'),
      contains('server-duty'),
    );
  });

  test('respons hilang lalu retry tidak membuat duty aktif ganda', () async {
    await insertPendingDuty('local-duty');
    await insertOutbox('event-duty-start', 'duty.started', {
      'duty_session_id': 'local-duty',
      'assignment_id': 'assignment-1',
    });
    remote.dutyStartError = Exception('response lost');

    final first = await syncAll();
    expect(first.retryable, 1);
    expect(
      (await database.dutySessionsDao.getDutySession('local-duty'))!.status,
      'pendingServer',
    );

    remote.dutyStartError = null;
    await database.syncStateDao.deleteSyncState('retry_schedule');
    await syncAll();

    final active = await database.dutySessionsDao.getActiveDutySession('guard-1');
    expect(active, matcher.isNotNull);
    expect(active!.status, 'active');
    final all = await database.select(database.dutySessions).get();
    expect(all.where((row) => row.status == 'active'), hasLength(1));
  });

  test('duty start terminal menyimpan penolakan dan alasan', () async {
    await insertPendingDuty('local-duty');
    await insertOutbox('event-duty-start', 'duty.started', {
      'duty_session_id': 'local-duty',
      'assignment_id': 'assignment-1',
    });
    remote.dutyStartError = httpError(409);

    await syncAll();

    final row = await database.dutySessionsDao.getDutySession('local-duty');
    expect(row!.status, 'rejected');
    final outbox = await database.outboxDao.getRejectedOutbox();
    expect(outbox.single.lastError, contains('409'));
  });

  test('422 ASSIGNMENT_ALREADY_COMPLETED menutup sesi lokal tanpa error persisten', () async {
    await insertPendingDuty('local-duty');
    await database.into(database.assignments).insert(AssignmentsCompanion.insert(
          id: 'assignment-1',
          scheduleId: 'schedule-1',
          guardUserId: 'guard-1',
          routeId: 'route-1',
          windowStartAt: DateTime.utc(2026, 12, 7, 8),
          windowEndAt: DateTime.utc(2026, 12, 7, 16),
          status: 'assigned',
        ));
    await insertOutbox('event-duty-start', 'duty.started', {
      'duty_session_id': 'local-duty',
      'assignment_id': 'assignment-1',
    });
    remote.dutyStartError = httpErrorWithCode(422, 'ASSIGNMENT_ALREADY_COMPLETED');

    final result = await syncAll();

    expect(
      (await database.dutySessionsDao.getDutySession('local-duty'))!.status,
      'completed',
    );
    expect(
      (await database.assignmentsDao.getAssignment('assignment-1'))!.status,
      'completed',
    );
    expect(result.rejected, 0);
    expect(await database.outboxDao.getPendingCount(), 0);
    expect(await database.outboxDao.getRejectedOutbox(), isEmpty);
  });

  test('start yang ditolak membuat checkout tanpa mapping ikut ditolak',
      () async {
    remote.dutyStartError = httpError(409);
    await insertOutbox(
      'event-duty-start',
      'duty.started',
      {'duty_session_id': 'local-duty', 'assignment_id': 'assignment-1'},
      createdAt: DateTime.utc(2026, 12, 7, 8, 0, 0),
    );
    await insertOutbox(
      'event-duty-end',
      'duty.end_requested',
      {
        'duty_session_id': 'local-duty',
        'check_out_device_at': DateTime.utc(2026, 12, 7, 9, 0, 0)
            .toIso8601String(),
      },
      createdAt: DateTime.utc(2026, 12, 7, 9, 0, 0),
    );

    final result = await syncAll();

    expect(result.rejected, 2);
    expect(result.retryable, 0);
    expect(await database.outboxDao.getPendingCount(), 0);
    expect(remote.calls, isNot(contains('duty.end')));
  });

  test('kegagalan jaringan pada start duty tetap diulang', () async {
    remote.dutyStartError = Exception('network down');
    await insertOutbox('event-duty-start', 'duty.started', {
      'duty_session_id': 'local-duty',
      'assignment_id': 'assignment-1',
    });

    final result = await syncAll();

    expect(result.retryable, 1);
    expect(result.rejected, 0);
    expect(await database.outboxDao.getPendingCount(), 1);
  });

  test('replays duty + patrol session + checkpoint events in order', () async {
    final t0 = DateTime.utc(2026, 12, 7, 8, 0, 0);
    final t1 = DateTime.utc(2026, 12, 7, 8, 0, 1);
    final t2 = DateTime.utc(2026, 12, 7, 8, 1, 0);
    final t3 = DateTime.utc(2026, 12, 7, 8, 1, 1);
    final t4 = DateTime.utc(2026, 12, 7, 9, 0, 0);
    final t5 = DateTime.utc(2026, 12, 7, 9, 0, 1);

    await insertOutbox(
      'event-duty-start',
      'duty.started',
      {
        'duty_session_id': 'local-duty',
        'assignment_id': 'assignment-1',
        'guard_user_id': 'guard-1',
        'device_id': 'local-device',
        'check_in_device_at': t0.toIso8601String(),
      },
      createdAt: t0,
    );
    await insertOutbox(
      'event-patrol-start',
      'patrol.start',
      {
        'patrol_session_id': 'local-patrol',
        'duty_session_id': 'local-duty',
        'assignment_id': 'assignment-1',
        'guard_user_id': 'guard-1',
        'route_id': 'route-1',
        'route_version': 1,
        'sequence_mode': 'fixed',
        'started_at': t1.toIso8601String(),
      },
      createdAt: t1,
    );
    await insertOutbox(
      'event-checkpoint',
      'patrol.checkpoint',
      {
        'patrol_event_id': 'patrol-event-1',
        'patrol_session_id': 'local-patrol',
        'checkpoint_id': 'checkpoint-1',
        'guard_user_id': 'guard-1',
        'sequence_number': 1,
        'scanned_at': t2.toIso8601String(),
        'photo_required': true,
        'photo_path': '/local/photo.jpg',
        'photo_sha256': 'a' * 64,
        'gps_latitude': -6.2,
        'gps_longitude': 106.8,
        'gps_accuracy_m': 4.5,
        'qr_signature': 'sig',
        'qr_public_key_used': 'key',
      },
      createdAt: t2,
    );
    await insertOutbox(
      'event-patrol-complete',
      'patrol.complete',
      {
        'patrol_session_id': 'local-patrol',
        'completed_at': t3.toIso8601String(),
      },
      createdAt: t3,
    );
    await insertOutbox(
      'event-duty-end',
      'duty.end_requested',
      {
        'duty_session_id': 'local-duty',
        'check_out_device_at': t4.toIso8601String(),
      },
      createdAt: t4,
    );
    // Ensure ordering uses created_at then insertion order.
    await insertOutbox(
      'event-unknown-noop',
      'unknown.noop',
      {},
      createdAt: t5,
    );

    // The unknown event cannot be sent; remove it from this ordering test.
    await (database.delete(database.outbox)
          ..where((t) => t.id.equals('event-unknown-noop')))
        .go();

    final result = await syncAll();

    expect(result.total, 5);
    expect(result.synced, 5);
    expect(result.rejected, 0);
    expect(result.retryable, 0);
    expect(await database.outboxDao.getPendingCount(), 0);

    expect(remote.calls.take(4).toList(), [
      'duty.start',
      'patrol.start',
      'checkpoint.push',
      'patrol.complete',
    ]);
    expect(remote.calls[4], 'duty.end');

    expect(remote.startDutyBody!['assignment_id'], 'assignment-1');
    expect(remote.startDutyBody!['check_in_device_at'], t0.toIso8601String());
    expect(remote.startPatrolBody!['duty_session_id'], 'server-duty');
    expect(remote.startPatrolBody!['route_id'], 'route-1');
    expect(
      remote.startPatrolBody!['started_at_device'],
      t1.toIso8601String(),
    );
    expect(remote.completedPatrolSessionId, 'server-patrol');
    expect(remote.completedAtDevice, t3.toIso8601String());
    expect(remote.endedDutySessionId, 'server-duty');
    expect(remote.checkOutDeviceAt, t4.toIso8601String());

    final pushBody = remote.pushedBodies.single;
    expect(pushBody['device_id'], 'server-device-1');
    expect(pushBody['sync_batch_id'], matcher.isNotEmpty);

    final events = (pushBody['events'] as List).cast<Map<String, dynamic>>();
    expect(events, hasLength(1));
    final event = events.single;
    expect(event['event_id'], 'event-checkpoint');
    expect(event['event_type'], 'patrol.checkpoint_scanned');
    expect(event['schema_version'], 1);
    expect(event['local_sequence'], matcher.isNotNull);
    expect((event['local_sequence'] as int) > 0, isTrue);
    expect(event['occurred_at'], t2.toIso8601String());
    expect(event['recorded_at_device'], t2.toIso8601String());

    final context = event['context'] as Map<String, dynamic>;
    expect(context['patrol_session_id'], 'server-patrol');
    expect(context['checkpoint_id'], 'checkpoint-1');

    final data = event['data'] as Map<String, dynamic>;
    expect(data['checkpoint_id'], 'checkpoint-1');
    expect(data['gps'], {
      'latitude': -6.2,
      'longitude': 106.8,
      'accuracy_meters': 4.5,
    });

    // Photo + QR evidence are tracked locally; checkpoint scan itself does not
    // pretend to upload media or verify QR server-side.
    expect(data.containsKey('photo_sha256'), isFalse);
    expect(data.containsKey('qr_signature'), isFalse);
  });

  test('maps accepted + duplicate checkpoint results to synced', () async {
    await insertOutbox('event-duplicate', 'patrol.checkpoint', {
      'patrol_session_id': 'local-patrol',
      'checkpoint_id': 'checkpoint-1',
      'scanned_at': DateTime.utc(2026, 12, 7, 8).toIso8601String(),
    });
    await database.syncStateDao.setSyncState(
      'patrol_id_map',
      jsonEncode({'local-patrol': 'server-patrol'}),
    );
    remote.pushResults = const [
      {'event_id': 'event-duplicate', 'status': 'duplicate', 'retryable': false},
    ];

    final result = await syncAll();

    expect(result.synced, 1);
    expect(await database.outboxDao.getOutboxEntry('event-duplicate'),
        matcher.isNotNull);
    final entry = await database.outboxDao.getOutboxEntry('event-duplicate');
    expect(entry!.status, 'synced');
  });

  test('retryable checkpoint results keep event pending and increment attempts',
      () async {
    await insertOutbox('event-retryable', 'patrol.checkpoint', {
      'patrol_session_id': 'local-patrol',
      'checkpoint_id': 'checkpoint-1',
      'scanned_at': DateTime.utc(2026, 12, 7, 8).toIso8601String(),
    });
    await database.syncStateDao.setSyncState(
      'patrol_id_map',
      jsonEncode({'local-patrol': 'server-patrol'}),
    );
    remote.pushResults = const [
      {
        'event_id': 'event-retryable',
        'status': 'retryable_error',
        'error_code': 'RETRYABLE_ERROR',
        'retryable': true,
      },
    ];

    final result = await syncAll();

    expect(result.retryable, 1);
    expect(await database.outboxDao.getPendingCount(), 1);
    final entry = await database.outboxDao.getOutboxEntry('event-retryable');
    expect(entry!.status, 'pending');
    expect(entry.attempts, 1);
    expect(entry.lastError, contains('RETRYABLE_ERROR'));
  });

  test('retryable checkpoint uses exponential backoff + next attempt scheduling',
      () async {
    await insertOutbox('event-backoff', 'patrol.checkpoint', {
      'patrol_session_id': 'local-patrol',
      'checkpoint_id': 'checkpoint-1',
      'scanned_at': DateTime.utc(2026, 12, 7, 8).toIso8601String(),
    });
    await database.syncStateDao.setSyncState(
      'patrol_id_map',
      jsonEncode({'local-patrol': 'server-patrol'}),
    );
    remote.pushResults = const [
      {
        'event_id': 'event-backoff',
        'status': 'retryable_error',
        'error_code': 'RETRYABLE_ERROR',
        'retryable': true,
      },
    ];

    await syncAll();

    final scheduleRaw =
        await database.syncStateDao.getSyncState('retry_schedule');
    expect(scheduleRaw, matcher.isNotNull);
    final schedule = jsonDecode(scheduleRaw!) as Map<String, dynamic>;
    final eventSchedule = schedule['event-backoff'] as Map<String, dynamic>;
    expect(eventSchedule['attempts'], 1);
    expect(eventSchedule['error'], contains('RETRYABLE_ERROR'));
    expect(eventSchedule['next_attempt_at'], matcher.isNotNull);

    final nextAttemptAt =
        DateTime.parse(eventSchedule['next_attempt_at'] as String).toUtc();
    final remaining = nextAttemptAt.difference(DateTime.now().toUtc());
    expect(remaining.inSeconds, inInclusiveRange(45, 60));

    // Immediate retry is filtered out; no new push is made.
    await syncAll();
    expect(remote.pushedBodies, hasLength(1));
  });

  test('network errors keep checkpoint pending and increment attempts',
      () async {
    await insertOutbox('event-network', 'patrol.checkpoint', {
      'patrol_session_id': 'local-patrol',
      'checkpoint_id': 'checkpoint-1',
      'scanned_at': DateTime.utc(2026, 12, 7, 8).toIso8601String(),
    });
    await database.syncStateDao.setSyncState(
      'patrol_id_map',
      jsonEncode({'local-patrol': 'server-patrol'}),
    );
    remote.failPush = true;

    final result = await syncAll();

    expect(result.retryable, 1);
    final entry = await database.outboxDao.getOutboxEntry('event-network');
    expect(entry!.status, 'pending');
    expect(entry.attempts, 1);
    expect(entry.lastError, contains('network down'));
  });

  test('rejected checkpoint results are marked rejected, not retried',
      () async {
    await insertOutbox('event-rejected', 'patrol.checkpoint', {
      'patrol_session_id': 'local-patrol',
      'checkpoint_id': 'checkpoint-1',
      'scanned_at': DateTime.utc(2026, 12, 7, 8).toIso8601String(),
    });
    await database.syncStateDao.setSyncState(
      'patrol_id_map',
      jsonEncode({'local-patrol': 'server-patrol'}),
    );
    remote.pushResults = const [
      {
        'event_id': 'event-rejected',
        'status': 'rejected',
        'error_code': 'FIXED_ROUTE_ORDER_VIOLATION',
        'retryable': false,
      },
    ];

    final result = await syncAll();

    expect(result.rejected, 1);
    expect(await database.outboxDao.getPendingCount(), 0);
    final entry = await database.outboxDao.getOutboxEntry('event-rejected');
    expect(entry!.status, 'rejected');
    expect(entry.lastError, contains('FIXED_ROUTE_ORDER_VIOLATION'));
  });

  test('unsupported events are marked rejected with an honest reason',
      () async {
    await insertOutbox('event-unknown', 'unknown.noop', {});

    final result = await syncAll();

    expect(result.rejected, 1);
    final entry = await database.outboxDao.getOutboxEntry('event-unknown');
    expect(entry!.status, 'rejected');
    expect(entry.lastError, contains('UNSUPPORTED_EVENT_TYPE'));
  });

  test('single-flight prevents concurrent syncAll calls', () async {
    await insertOutbox('event-single', 'patrol.checkpoint', {
      'patrol_session_id': 'local-patrol',
      'checkpoint_id': 'checkpoint-1',
      'scanned_at': DateTime.utc(2026, 12, 7, 8).toIso8601String(),
    });
    await database.syncStateDao.setSyncState(
      'patrol_id_map',
      jsonEncode({'local-patrol': 'server-patrol'}),
    );

    final first = syncAll();
    final second = await syncAll();
    await first;

    expect(second.alreadyRunning, isTrue);
    expect(second.total, 0);
  });
}
