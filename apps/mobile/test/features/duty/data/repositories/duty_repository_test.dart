import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matcher/matcher.dart' as matcher;
import 'package:secpat_mobile/core/database/app_database.dart' hide DutySession;
import 'package:secpat_mobile/core/sync/local_sequence_generator.dart';
import 'package:secpat_mobile/features/duty/data/datasources/duty_local_datasource.dart';
import 'package:secpat_mobile/features/duty/data/datasources/duty_remote_datasource.dart';
import 'package:secpat_mobile/features/duty/data/repositories/duty_repository_impl.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_session.dart';
import 'package:secpat_mobile/features/patrol/data/datasources/patrol_local_datasource.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/checkpoint.dart' as domain_cp;
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_event.dart' as domain_patrol;
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart' as domain_ps;
import 'package:secpat_mobile/features/patrol/domain/entities/route.dart' as domain_route;
import 'package:secpat_mobile/features/patrol/domain/entities/route_checkpoint.dart' as domain_rcp;
import 'package:secpat_mobile/features/patrol/domain/entities/checklist_item.dart' as domain_cl;
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_finding.dart' as domain_finding;

class _FakeDutyRemoteDataSource implements DutyRemoteDataSource {
  @override
  Future<DutySession> checkIn({
    required String assignmentId,
    required String guardUserId,
    required String deviceId,
    required DateTime checkInAt,
  }) =>
      throw UnimplementedError();

  @override
  Future<DutySession> checkOut({
    required String dutySessionId,
    required DateTime checkOutAt,
  }) =>
      throw UnimplementedError();

  @override
  Future<DutySession> syncDutySession(DutySession session) =>
      throw UnimplementedError();
}

class _FakePatrolLocalDataSource implements PatrolLocalDataSource {
  @override
  Future<domain_ps.PatrolSession?> getActivePatrolSession(String guardUserId) => throw UnimplementedError();

  @override
  Future<domain_ps.PatrolSession?> getActivePatrolSessionForDuty(String dutySessionId) => Future.value(null);

  @override
  Future<void> insertPatrolSession(domain_ps.PatrolSession session) => throw UnimplementedError();

  @override
  Future<void> updatePatrolSession(domain_ps.PatrolSession session) => throw UnimplementedError();
  @override
  Future<void> completeActivePatrolSessionsForDuty(String dutySessionId, DateTime completedTime) => throw UnimplementedError();

  @override
  Future<domain_ps.PatrolSession?> getPatrolSession(String id) => throw UnimplementedError();

  @override
  Future<int> countPatrolSessionsForDutyRoute(
    String dutySessionId,
    String routeId,
  ) =>
      Future.value(0);

  @override
  Stream<domain_ps.PatrolSession?> watchActivePatrolSession(String guardUserId) => throw UnimplementedError();

  @override
  Future<void> insertPatrolEvent(domain_patrol.PatrolEvent event) => throw UnimplementedError();

  @override
  Future<List<domain_patrol.PatrolEvent>> getPatrolEvents(String patrolSessionId) => throw UnimplementedError();

  @override
  Future<domain_patrol.PatrolEvent?> getPatrolEvent(String id) => throw UnimplementedError();

  @override
  Future<domain_cp.Checkpoint?> getCheckpoint(String id) => throw UnimplementedError();

  @override
  Future<void> insertFinding(domain_finding.PatrolFinding finding) =>
      throw UnimplementedError();

  @override
  Future<List<domain_finding.PatrolFinding>> getFindings(
    String patrolSessionId,
  ) =>
      throw UnimplementedError();

  @override
  Future<List<domain_cp.Checkpoint>> getCheckpointsByRoute(String routeId) => throw UnimplementedError();

  @override
  Future<void> insertCheckpoint(domain_cp.Checkpoint checkpoint) => throw UnimplementedError();

  @override
  Future<void> updateCheckpoint(domain_cp.Checkpoint checkpoint) => throw UnimplementedError();

  @override
  Future<domain_route.Route?> getRoute(String id) => throw UnimplementedError();

  @override
  Future<List<domain_rcp.RouteCheckpoint>> getRouteCheckpoints(String routeId) => throw UnimplementedError();
  @override
  Future<List<domain_cl.ChecklistItem>> getChecklistItems(String checkpointId) => throw UnimplementedError();

  @override
  Future<void> insertRoute(domain_route.Route route) => throw UnimplementedError();

  @override
  Future<void> insertRouteCheckpoints(List<domain_rcp.RouteCheckpoint> checkpoints) => throw UnimplementedError();
}

void main() {
  late AppDatabase database;
  late DutyRepositoryImpl repository;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    database = AppDatabase.forTesting();
    repository = DutyRepositoryImpl(
      DutyLocalDataSourceImpl(database.dutySessionsDao, database.schedulesDao),
      _FakeDutyRemoteDataSource(),
      database.outboxDao,
      LocalSequenceGenerator(database.syncStateDao),
      _FakePatrolLocalDataSource(),
    );
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> insertMasterData({
    required String shiftId,
    required String shiftName,
    required String routeId,
    required String routeName,
  }) async {
    await database.shiftsDao.insertShift(ShiftsCompanion.insert(
      id: shiftId,
      code: shiftId,
      name: shiftName,
      startsAt: '08:00',
      endsAt: '16:00',
    ));
    await database.routesDao.insertRoute(RoutesCompanion.insert(
      id: routeId,
      code: routeId,
      name: routeName,
      sequenceMode: 'fixed',
      createdByUserId: 'supervisor-1',
    ));
  }

  Future<void> insertSchedule({
    required String id,
    required String shiftId,
    required DateTime dutyDate,
    String status = 'published',
  }) async {
    final startsAt = dutyDate.add(const Duration(hours: 8));
    await database.schedulesDao.insertSchedule(SchedulesCompanion.insert(
      id: id,
      shiftId: shiftId,
      dutyDate: dutyDate,
      startsAt: startsAt,
      endsAt: startsAt.add(const Duration(hours: 8)),
      status: status,
      createdByUserId: 'supervisor-1',
    ));
  }

  Future<void> insertAssignment({
    required String id,
    required String scheduleId,
    required String guardUserId,
    required String routeId,
    required DateTime windowStartAt,
    required DateTime windowEndAt,
    String status = 'active',
  }) async {
    await database.assignmentsDao.insertAssignment(AssignmentsCompanion.insert(
      id: id,
      scheduleId: scheduleId,
      guardUserId: guardUserId,
      routeId: routeId,
      windowStartAt: windowStartAt,
      windowEndAt: windowEndAt,
      expectedPatrolCount: const Value(2),
      status: status,
    ));
  }

  test("getTodaySchedules returns only today's published assignment for the guard",
      () async {
    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);
    final windowStart = today.add(const Duration(hours: 7));
    final windowEnd = today.add(const Duration(hours: 17));

    await insertMasterData(
      shiftId: 'shift-1',
      shiftName: 'Pagi',
      routeId: 'route-1',
      routeName: 'Rute Utama',
    );
    await insertMasterData(
      shiftId: 'shift-2',
      shiftName: 'Malam',
      routeId: 'route-2',
      routeName: 'Rute Malam',
    );

    await insertSchedule(
      id: 'schedule-1',
      shiftId: 'shift-1',
      dutyDate: today,
    );
    await insertSchedule(
      id: 'schedule-yesterday',
      shiftId: 'shift-2',
      dutyDate: today.subtract(const Duration(days: 1)),
    );

    await insertAssignment(
      id: 'assignment-1',
      scheduleId: 'schedule-1',
      guardUserId: 'guard-1',
      routeId: 'route-1',
      windowStartAt: windowStart,
      windowEndAt: windowEnd,
    );
    await insertAssignment(
      id: 'assignment-other-guard',
      scheduleId: 'schedule-1',
      guardUserId: 'guard-2',
      routeId: 'route-1',
      windowStartAt: windowStart,
      windowEndAt: windowEnd,
    );
    await insertAssignment(
      id: 'assignment-yesterday',
      scheduleId: 'schedule-yesterday',
      guardUserId: 'guard-1',
      routeId: 'route-2',
      windowStartAt: windowStart.subtract(const Duration(days: 1)),
      windowEndAt: windowEnd.subtract(const Duration(days: 1)),
    );

    final schedules = await repository.getTodaySchedules('guard-1');

    expect(schedules, hasLength(1));
    final schedule = schedules.single;
    expect(schedule.assignmentId, 'assignment-1');
    expect(schedule.routeName, 'Rute Utama');
    expect(schedule.shiftName, 'Pagi');
    expect(schedule.expectedPatrolCount, 2);
    expect(schedule.windowStartAt.toUtc(), windowStart);
    expect(schedule.windowEndAt.toUtc(), windowEnd);
  });

  test('getTodaySchedules includes assignments the server marks assigned or accepted',
      () async {
    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);

    await insertMasterData(
      shiftId: 'shift-1',
      shiftName: 'Pagi',
      routeId: 'route-1',
      routeName: 'Rute Utama',
    );
    await insertSchedule(id: 'schedule-assigned', shiftId: 'shift-1', dutyDate: today);
    await insertAssignment(
      id: 'assignment-assigned',
      scheduleId: 'schedule-assigned',
      guardUserId: 'guard-1',
      routeId: 'route-1',
      windowStartAt: today.add(const Duration(hours: 7)),
      windowEndAt: today.add(const Duration(hours: 17)),
      status: 'assigned',
    );
    await insertAssignment(
      id: 'assignment-accepted',
      scheduleId: 'schedule-assigned',
      guardUserId: 'guard-1',
      routeId: 'route-1',
      windowStartAt: today.add(const Duration(hours: 7)),
      windowEndAt: today.add(const Duration(hours: 17)),
      status: 'accepted',
    );

    final schedules = await repository.getTodaySchedules('guard-1');

    expect(
      schedules.map((schedule) => schedule.assignmentId),
      containsAll(['assignment-assigned', 'assignment-accepted']),
    );
  });

  test('getAssignment returns the assignment with schedule context', () async {
    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);

    await insertMasterData(
      shiftId: 'shift-1',
      shiftName: 'Pagi',
      routeId: 'route-1',
      routeName: 'Rute Utama',
    );
    await insertSchedule(
      id: 'schedule-1',
      shiftId: 'shift-1',
      dutyDate: today,
    );
    await insertAssignment(
      id: 'assignment-1',
      scheduleId: 'schedule-1',
      guardUserId: 'guard-1',
      routeId: 'route-1',
      windowStartAt: today.add(const Duration(hours: 7)),
      windowEndAt: today.add(const Duration(hours: 17)),
    );

    final assignment = await repository.getAssignment('assignment-1');

    expect(assignment, matcher.isNotNull);
    expect(assignment!.assignmentId, 'assignment-1');
    expect(assignment.scheduleId, 'schedule-1');
    expect(assignment.scheduleStatus, 'published');
    expect(assignment.assignmentStatus, 'active');
    expect(assignment.earlyStartMinutes, 30);
    expect(assignment.lateGraceMinutes, 30);
  });

  test('checkIn enqueues duty.started with a JSON payload and matching key',
      () async {
    final checkInAt = DateTime.utc(2026, 12, 7, 8, 0, 0);

    final session = await repository.checkIn(
      assignmentId: 'assignment-1',
      guardUserId: 'guard-1',
      deviceId: 'device-1',
      checkInAt: checkInAt,
    );

    expect(session.status, 'pendingServer');
    expect(session.checkInDeviceAt, checkInAt);

    final pending = await database.outboxDao.getPendingOutbox();
    expect(pending, hasLength(1));
    final entry = pending.single;
    expect(entry.eventType, 'duty.started');

    final payload = jsonDecode(entry.payloadJson) as Map<String, dynamic>;
    expect(payload['duty_session_id'], session.id);
    expect(payload['assignment_id'], 'assignment-1');
    expect(payload['guard_user_id'], 'guard-1');
    expect(payload['device_id'], 'device-1');
    expect(payload['check_in_device_at'], checkInAt.toIso8601String());
    expect(payload['idempotency_key'], entry.idempotencyKey);
  });

  test('checkOut enqueues duty.end_requested with a JSON payload', () async {
    final checkInAt = DateTime.utc(2026, 12, 7, 8, 0, 0);
    final checkOutAt = DateTime.utc(2026, 12, 7, 16, 0, 0);

    final session = await repository.checkIn(
      assignmentId: 'assignment-1',
      guardUserId: 'guard-1',
      deviceId: 'device-1',
      checkInAt: checkInAt,
    );

    final completed = await repository.checkOut(
      dutySessionId: session.id,
      checkOutAt: checkOutAt,
    );

    expect(completed.status, 'completed');
    expect(completed.checkOutDeviceAt, checkOutAt);

    final pending = await database.outboxDao.getPendingOutbox();
    expect(pending, hasLength(2));
    final entry = pending.firstWhere(
      (item) => item.eventType == 'duty.end_requested',
    );
    expect(entry.eventType, 'duty.end_requested');

    final payload = jsonDecode(entry.payloadJson) as Map<String, dynamic>;
    expect(payload['duty_session_id'], session.id);
    expect(payload['check_out_device_at'], checkOutAt.toIso8601String());
    expect(payload['idempotency_key'], entry.idempotencyKey);
  });

  test('offline duty start does not create an active local session', () async {
    final offlineRepository = DutyRepositoryImpl(
      DutyLocalDataSourceImpl(database.dutySessionsDao, database.schedulesDao),
      _FakeDutyRemoteDataSource(),
      database.outboxDao,
      LocalSequenceGenerator(database.syncStateDao),
      _FakePatrolLocalDataSource(),
      isOnline: () async => false,
    );

    await expectLater(
      offlineRepository.checkIn(
        assignmentId: 'assignment-1',
        guardUserId: 'guard-1',
        deviceId: 'device-1',
        checkInAt: DateTime.utc(2026, 12, 7, 8),
      ),
      throwsA(isA<Exception>()),
    );

    expect(await offlineRepository.getActiveDutySession('guard-1'), matcher.isNull);
  });
}
