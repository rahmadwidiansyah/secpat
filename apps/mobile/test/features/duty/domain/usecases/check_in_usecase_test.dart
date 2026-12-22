import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matcher/matcher.dart' as matcher;
import 'package:secpat_mobile/core/database/app_database.dart' hide DutySession;
import 'package:secpat_mobile/core/sync/local_sequence_generator.dart';
import 'package:secpat_mobile/features/duty/data/datasources/duty_local_datasource.dart';
import 'package:secpat_mobile/features/duty/data/datasources/duty_remote_datasource.dart';
import 'package:secpat_mobile/features/duty/data/repositories/duty_repository_impl.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_session.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_validation_exception.dart';
import 'package:secpat_mobile/features/duty/domain/usecases/check_in_usecase.dart';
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
  Future<domain_ps.PatrolSession?> getActivePatrolSessionForDuty(String dutySessionId) => throw UnimplementedError();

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
  late CheckInUseCase checkInUseCase;

  final dutyDate = DateTime.utc(2026, 12, 7);
  final windowStart = dutyDate.add(const Duration(hours: 8));
  final windowEnd = dutyDate.add(const Duration(hours: 16));

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() async {
    database = AppDatabase.forTesting();
    repository = DutyRepositoryImpl(
      DutyLocalDataSourceImpl(database.dutySessionsDao, database.schedulesDao),
      _FakeDutyRemoteDataSource(),
      database.outboxDao,
      LocalSequenceGenerator(database.syncStateDao),
      _FakePatrolLocalDataSource(),
    );
    checkInUseCase = CheckInUseCase(repository);

    await database.schedulesDao.insertSchedule(SchedulesCompanion.insert(
      id: 'schedule-1',
      shiftId: 'shift-1',
      dutyDate: dutyDate,
      startsAt: windowStart,
      endsAt: windowEnd,
      status: 'published',
      createdByUserId: 'supervisor-1',
    ));
    await database.assignmentsDao.insertAssignment(AssignmentsCompanion.insert(
      id: 'assignment-1',
      scheduleId: 'schedule-1',
      guardUserId: 'guard-1',
      routeId: 'route-1',
      windowStartAt: windowStart,
      windowEndAt: windowEnd,
      status: 'active',
    ));
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> insertActiveDutySession() async {
    await database.dutySessionsDao.insertDutySession(
      DutySessionsCompanion.insert(
        id: 'duty-active',
        assignmentId: 'assignment-1',
        guardUserId: 'guard-1',
        deviceId: 'device-1',
        status: 'active',
        checkInDeviceAt: Value(windowStart),
      ),
    );
  }

  test('rejects check-in when the guard already has an active session',
      () async {
    await insertActiveDutySession();

    expect(
      () => checkInUseCase(
        assignmentId: 'assignment-1',
        guardUserId: 'guard-1',
        deviceId: 'device-1',
        checkInAt: windowStart.add(const Duration(hours: 1)),
      ),
      throwsA(isA<DutyValidationException>().having(
        (e) => e.message,
        'message',
        contains('aktif'),
      )),
    );
  });

  test('rejects check-in before the early start window', () async {
    expect(
      () => checkInUseCase(
        assignmentId: 'assignment-1',
        guardUserId: 'guard-1',
        deviceId: 'device-1',
        checkInAt: windowStart.subtract(const Duration(hours: 1)),
      ),
      throwsA(isA<DutyValidationException>().having(
        (e) => e.message,
        'message',
        contains('belum'),
      )),
    );
  });

  test('rejects check-in after the late grace window', () async {
    expect(
      () => checkInUseCase(
        assignmentId: 'assignment-1',
        guardUserId: 'guard-1',
        deviceId: 'device-1',
        checkInAt: windowEnd.add(const Duration(hours: 2)),
      ),
      throwsA(isA<DutyValidationException>().having(
        (e) => e.message,
        'message',
        contains('berakhir'),
      )),
    );
  });

  test('rejects check-in when the assignment belongs to another guard',
      () async {
    expect(
      () => checkInUseCase(
        assignmentId: 'assignment-1',
        guardUserId: 'guard-2',
        deviceId: 'device-1',
        checkInAt: windowStart.add(const Duration(hours: 1)),
      ),
      throwsA(isA<DutyValidationException>().having(
        (e) => e.message,
        'message',
        contains('bukan untuk'),
      )),
    );
  });

  test('rejects check-in when the schedule is not published', () async {
    await database.schedulesDao.insertSchedule(SchedulesCompanion.insert(
      id: 'schedule-draft',
      shiftId: 'shift-1',
      dutyDate: dutyDate,
      startsAt: windowStart,
      endsAt: windowEnd,
      status: 'draft',
      createdByUserId: 'supervisor-1',
    ));
    await database.assignmentsDao.insertAssignment(AssignmentsCompanion.insert(
      id: 'assignment-draft',
      scheduleId: 'schedule-draft',
      guardUserId: 'guard-1',
      routeId: 'route-1',
      windowStartAt: windowStart,
      windowEndAt: windowEnd,
      status: 'active',
    ));

    expect(
      () => checkInUseCase(
        assignmentId: 'assignment-draft',
        guardUserId: 'guard-1',
        deviceId: 'device-1',
        checkInAt: windowStart.add(const Duration(hours: 1)),
      ),
      throwsA(isA<DutyValidationException>().having(
        (e) => e.message,
        'message',
        contains('dipublikasikan'),
      )),
    );
  });

  test('rejects check-in for an unknown assignment', () async {
    expect(
      () => checkInUseCase(
        assignmentId: 'assignment-missing',
        guardUserId: 'guard-1',
        deviceId: 'device-1',
        checkInAt: windowStart.add(const Duration(hours: 1)),
      ),
      throwsA(isA<DutyValidationException>().having(
        (e) => e.message,
        'message',
        contains('tidak ditemukan'),
      )),
    );
  });

  test('accepts check-in for an assignment the server marks assigned', () async {
    await (database.update(database.assignments)
          ..where((table) => table.id.equals('assignment-1')))
        .write(const AssignmentsCompanion(status: Value('assigned')));

    final session = await checkInUseCase(
      assignmentId: 'assignment-1',
      guardUserId: 'guard-1',
      deviceId: 'device-1',
      checkInAt: windowStart.add(const Duration(hours: 1)),
    );

    expect(session.assignmentId, 'assignment-1');
    expect(session.status, 'pendingServer');
  });

  test('creates the duty session inside the early start window', () async {
    final checkInAt = windowStart.subtract(const Duration(minutes: 10));

    final session = await checkInUseCase(
      assignmentId: 'assignment-1',
      guardUserId: 'guard-1',
      deviceId: 'device-1',
      checkInAt: checkInAt,
    );

    expect(session.status, 'pendingServer');
    expect(session.checkInDeviceAt, checkInAt);

    final stored = await database.dutySessionsDao.getDutySession(session.id);
    expect(stored, matcher.isNotNull);
    expect(stored!.guardUserId, 'guard-1');
  });
}
