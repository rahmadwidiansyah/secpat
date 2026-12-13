import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matcher/matcher.dart' as matcher;
import 'package:secpat_mobile/core/database/app_database.dart';

void main() {
  late AppDatabase database;

  setUpAll(() {
    // Drift requires this for in-memory databases in tests
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() async {
    // Use in-memory database for testing
    database = AppDatabase.forTesting();
  });

  tearDown(() async {
    await database.close();
  });

  group('AppDatabase schema', () {
    test('creates all tables with correct columns', () async {
      // Verify all expected tables exist by checking schema
      final tables = await database.customSelect(
        'SELECT name FROM sqlite_master WHERE type="table" AND name NOT LIKE "sqlite_%" AND name NOT LIKE "sqlite_autoindex_%" AND name NOT LIKE "drift_%"',
      ).get();

      final tableNames = tables.map((t) => t.data['name'] as String).toSet();

      // Core tables
      expect(tableNames, matcher.contains('users'));
      expect(tableNames, matcher.contains('devices'));
      expect(tableNames, matcher.contains('duty_sessions'));
      expect(tableNames, matcher.contains('patrol_sessions'));
      expect(tableNames, matcher.contains('patrol_events'));
      expect(tableNames, matcher.contains('checkpoints'));
      expect(tableNames, matcher.contains('routes'));
      expect(tableNames, matcher.contains('route_checkpoints'));
      expect(tableNames, matcher.contains('schedules'));
      expect(tableNames, matcher.contains('assignments'));
      expect(tableNames, matcher.contains('incidents'));
      expect(tableNames, matcher.contains('outbox'));
      expect(tableNames, matcher.contains('media_assets'));
      expect(tableNames, matcher.contains('sync_state'));

      // Verify key columns on critical tables
      final dutyColumns = await database.customSelect(
        'PRAGMA table_info(duty_sessions)',
      ).get();
      final dutyColumnNames = dutyColumns.map((c) => c.data['name'] as String).toSet();
      expect(dutyColumnNames, matcher.containsAll([
        'id', 'assignment_id', 'guard_user_id', 'device_id', 'status',
        'check_in_server_at', 'check_out_server_at', 'check_in_device_at',
        'check_out_device_at', 'synced_at'
      ]));

      final patrolEventColumns = await database.customSelect(
        'PRAGMA table_info(patrol_events)',
      ).get();
      final patrolEventColumnNames = patrolEventColumns.map((c) => c.data['name'] as String).toSet();
      expect(patrolEventColumnNames, matcher.containsAll([
        'id', 'patrol_session_id', 'checkpoint_id', 'event_type', 'sequence_order',
        'latitude', 'longitude', 'gps_accuracy_m', 'photo_path', 'photo_sha256',
        'selfie_path', 'selfie_sha256', 'face_result', 'face_liveness',
        'face_model_version', 'occurred_at_device', 'occurred_at_server',
        'synced_at', 'idempotency_key'
      ]));

      final outboxColumns = await database.customSelect(
        'PRAGMA table_info(outbox)',
      ).get();
      final outboxColumnNames = outboxColumns.map((c) => c.data['name'] as String).toSet();
      expect(outboxColumnNames, matcher.containsAll([
        'id', 'event_type', 'payload_json', 'idempotency_key', 'status',
        'attempts', 'last_error', 'created_at', 'sent_at'
      ]));
    });

    test('duty session insert and query', () async {
      final dutyDao = database.dutySessionsDao;

      // Truncate to seconds to match database precision
      final now = DateTime.now().toUtc();
      final truncatedNow = DateTime(now.year, now.month, now.day, now.hour, now.minute, now.second, 0, 0);
      final dutySession = DutySessionsCompanion.insert(
        id: 'duty-1',
        assignmentId: 'assignment-1',
        guardUserId: 'guard-1',
        deviceId: 'device-1',
        status: 'active',
        checkInDeviceAt: Value(truncatedNow),
      );

      await dutyDao.insertDutySession(dutySession);

      final found = await dutyDao.getDutySession('duty-1');
      expect(found, matcher.isNotNull);
      expect(found!.id, 'duty-1');
      expect(found.assignmentId, 'assignment-1');
      expect(found.guardUserId, 'guard-1');
      expect(found.status, 'active');
      expect(found.checkInDeviceAt, truncatedNow);
    });

    test('active duty session query tolerates duplicates from retried check-ins', () async {
      final dutyDao = database.dutySessionsDao;

      for (final (id, checkInAt) in [
        ('duty-old', DateTime.utc(2026, 12, 10, 1)),
        ('duty-new', DateTime.utc(2026, 12, 10, 2)),
      ]) {
        await dutyDao.insertDutySession(DutySessionsCompanion.insert(
          id: id,
          assignmentId: 'assignment-1',
          guardUserId: 'guard-1',
          deviceId: 'device-1',
          status: 'active',
          checkInDeviceAt: Value(checkInAt),
        ));
      }

      final active = await dutyDao.getActiveDutySession('guard-1');

      expect(active?.id, 'duty-new');
    });

    test('patrol event idempotency key unique constraint', () async {
      final patrolDao = database.patrolEventsDao;

      final event1 = PatrolEventsCompanion.insert(
        id: 'event-1',
        patrolSessionId: 'patrol-1',
        checkpointId: 'cp-1',
        eventType: 'checkpoint',
        sequenceOrder: 1,
        idempotencyKey: 'idem-1',
        occurredAtDevice: DateTime.now().toUtc(),
      );

      final event2 = PatrolEventsCompanion.insert(
        id: 'event-2',
        patrolSessionId: 'patrol-1',
        checkpointId: 'cp-2',
        eventType: 'checkpoint',
        sequenceOrder: 2,
        idempotencyKey: 'idem-1', // Duplicate
        occurredAtDevice: DateTime.now().toUtc(),
      );

      await patrolDao.insertPatrolEvent(event1);

      expect(
        () async => await patrolDao.insertPatrolEvent(event2),
        throwsA(isA<Exception>()),
      );
    });

    test('outbox insert and acknowledged update', () async {
      final outboxDao = database.outboxDao;

      // Truncate to seconds to match database precision
      final now = DateTime.now().toUtc();
      final truncatedNow = DateTime(now.year, now.month, now.day, now.hour, now.minute, now.second, 0, 0);
      final outboxEntry = OutboxCompanion.insert(
        id: 'outbox-1',
        eventType: 'patrol.checkpoint',
        payloadJson: '{"checkpoint_id":"cp-1"}',
        idempotencyKey: 'idem-outbox-1',
        status: Value('pending'),
        attempts: Value(0),
        createdAt: truncatedNow,
      );

      await outboxDao.insertOutbox(outboxEntry);

      var found = await outboxDao.getOutboxEntry('outbox-1');
      expect(found, matcher.isNotNull);
      expect(found!.status, 'pending');

      await outboxDao.markOutboxSynced('outbox-1', truncatedNow);

      found = await outboxDao.getOutboxEntry('outbox-1');
      expect(found!.status, 'synced');
      expect(found.sentAt, truncatedNow);
    });

    test('checkpoint QR public key storage', () async {
      final checkpointDao = database.checkpointsDao;

      final checkpoint = CheckpointsCompanion.insert(
        id: 'cp-1',
        zoneId: 'zone-1',
        code: 'CP-001',
        name: 'Checkpoint 1',
        requiresPhoto: const Value(true),
        isActive: const Value(true),
        qrPublicKey: Value('base64-public-key-123'),
        qrKeyVersion: Value(1),
        qrValidityDays: Value(90),
        qrGraceDays: Value(7),
      );

      await checkpointDao.insertCheckpoint(checkpoint);

      final found = await checkpointDao.getCheckpoint('cp-1');
      expect(found, matcher.isNotNull);
      expect(found!.qrPublicKey, 'base64-public-key-123');
      expect(found.qrKeyVersion, 1);
      expect(found.qrValidityDays, 90);
      expect(found.qrGraceDays, 7);
    });

    test('route checkpoint sequence order', () async {
      final routeCheckpointDao = database.routeCheckpointsDao;

      await routeCheckpointDao.insertRouteCheckpoint(RouteCheckpointsCompanion.insert(
        id: 'rc-1',
        routeId: 'route-1',
        checkpointId: 'cp-1',
        sequenceOrder: 1,
        isRequired: const Value(true),
        photoRequired: const Value(false),
      ));

      await routeCheckpointDao.insertRouteCheckpoint(RouteCheckpointsCompanion.insert(
        id: 'rc-2',
        routeId: 'route-1',
        checkpointId: 'cp-2',
        sequenceOrder: 2,
        isRequired: const Value(true),
        photoRequired: const Value(true),
      ));

      final checkpoints = await routeCheckpointDao.getRouteCheckpoints('route-1');
      expect(checkpoints.length, 2);
      expect(checkpoints[0].sequenceOrder, 1);
      expect(checkpoints[1].sequenceOrder, 2);
      expect(checkpoints[0].isRequired, true);
      expect(checkpoints[1].photoRequired, true);
    });

    test('schedule with shift and assignment', () async {
      final scheduleDao = database.schedulesDao;
      final assignmentDao = database.assignmentsDao;

      final now = DateTime.now().toUtc();
      final today = DateTime(now.year, now.month, now.day).toUtc();

      await scheduleDao.insertSchedule(SchedulesCompanion.insert(
        id: 'schedule-1',
        shiftId: 'shift-1',
        dutyDate: today,
        startsAt: now,
        endsAt: now.add(const Duration(hours: 8)),
        earlyStartMinutes: const Value(30),
        lateGraceMinutes: const Value(30),
        status: 'published',
        createdByUserId: 'supervisor-1',
        version: const Value(1),
      ));

      await assignmentDao.insertAssignment(AssignmentsCompanion.insert(
        id: 'assignment-1',
        scheduleId: 'schedule-1',
        guardUserId: 'guard-1',
        routeId: 'route-1',
        windowStartAt: now,
        windowEndAt: now.add(const Duration(hours: 10)),
        expectedPatrolCount: const Value(2),
        status: 'active',
      ));

      final schedules = await scheduleDao.getTodaysSchedules('guard-1');
      expect(schedules.length, 1);
      expect(schedules[0].schedule.id, 'schedule-1');
      expect(schedules[0].assignment.id, 'assignment-1');
      expect(schedules[0].assignment.expectedPatrolCount, 2);
    });
  });
}