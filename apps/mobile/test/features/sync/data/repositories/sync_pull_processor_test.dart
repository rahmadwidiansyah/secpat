import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matcher/matcher.dart' as matcher;
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/features/sync/data/repositories/sync_pull_processor.dart';

void main() {
  late AppDatabase database;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() async {
    database = AppDatabase.forTesting();
    await database.into(database.buildings).insert(BuildingsCompanion.insert(
          id: 'building-1',
          code: 'B1',
          name: 'Building 1',
        ));
    await database.into(database.zones).insert(ZonesCompanion.insert(
          id: 'zone-1',
          buildingId: 'building-1',
          code: 'Z1',
          name: 'Zone 1',
        ));
  });

  tearDown(() async {
    await database.close();
  });

  test('applies checkpoint create + update + delete changes', () async {
    final processor = SyncPullProcessor(database);

    await processor.apply(const [
      {
        'entity_type': 'checkpoint',
        'entity_id': 'checkpoint-1',
        'operation': 'upsert',
        'payload': {
          'id': 'checkpoint-1',
          'zone_id': 'zone-1',
          'code': 'CP1',
          'name': 'Checkpoint 1',
          'requires_photo': true,
          'is_active': true,
        },
      },
    ]);

    var checkpoint = await database.checkpointsDao.getCheckpoint('checkpoint-1');
    expect(checkpoint, matcher.isNotNull);
    expect(checkpoint!.name, 'Checkpoint 1');
    expect(checkpoint.requiresPhoto, isTrue);

    await processor.apply(const [
      {
        'entity_type': 'checkpoint',
        'entity_id': 'checkpoint-1',
        'operation': 'update',
        'payload': {
          'id': 'checkpoint-1',
          'name': 'Checkpoint 1 Updated',
          'requires_photo': false,
        },
      },
    ]);

    checkpoint = await database.checkpointsDao.getCheckpoint('checkpoint-1');
    expect(checkpoint!.name, 'Checkpoint 1 Updated');
    expect(checkpoint.requiresPhoto, isFalse);

    await processor.apply(const [
      {
        'entity_type': 'checkpoint',
        'entity_id': 'checkpoint-1',
        'operation': 'delete',
        'payload': {},
      },
    ]);

    expect(await database.checkpointsDao.getCheckpoint('checkpoint-1'), matcher.isNull);
  });

  test('stores the server selfie challenge plan from a patrol session change', () async {
    final processor = SyncPullProcessor(database);
    await database.into(database.routes).insert(RoutesCompanion.insert(
          id: 'route-1',
          code: 'R1',
          name: 'Route 1',
          sequenceMode: 'fixed',
          createdByUserId: 'admin',
        ));
    await database.into(database.patrolSessions).insert(
          PatrolSessionsCompanion.insert(
            id: 'local-session-1',
            dutySessionId: 'duty-1',
            guardUserId: 'guard-1',
            assignmentId: 'assignment-1',
            routeId: 'route-1',
            routeVersionSnapshot: 1,
            sequenceModeSnapshot: 'fixed',
            status: 'active',
          ),
        );
    await database.syncStateDao.setSyncState(
      'patrol_id_map',
      '{"local-session-1":"session-1"}',
    );

    await processor.apply(const [
      {
        'entity_type': 'patrol_session',
        'entity_id': 'session-1',
        'operation': 'upsert',
        'payload': {
          'id': 'session-1',
          'route_id': 'route-1',
          'selfie_challenges': ['cp-1', 'cp-2'],
        },
      },
    ]);

    final route = await (database.select(database.routes)
          ..where((t) => t.id.equals('route-1')))
        .getSingle();
    expect(route.selfieChallenges, '["cp-1","cp-2"]');
  });

  test('applies an own patrol finding change to its local row', () async {
    await database.patrolFindingsDao.insertFinding(
          PatrolFindingsCompanion.insert(
            id: 'finding-1',
            patrolSessionId: 'ps-1',
            source: 'manual',
            note: 'Kunci rusak',
            urgency: 'high',
            handlingStatus: 'open',
            occurredAtDevice: DateTime.utc(2026, 12, 7, 12),
            createdAt: DateTime.now().toUtc(),
          ),
        );

    final processor = SyncPullProcessor(database);
    await processor.apply([
      {
        'entity_type': 'patrol_finding',
        'entity_id': 'srv-finding-1',
        'operation': 'upsert',
        'payload': {
          'id': 'srv-finding-1',
          'client_finding_uuid': 'finding-1',
          'handling_status': 'resolved',
          'resolution_note': 'Kunci diganti',
          'resolved_at': '2026-12-07T13:00:00Z',
        },
      },
    ]);

    final row = await database.patrolFindingsDao.getFinding('finding-1');
    expect(row, matcher.isNotNull);
    expect(row!.serverFindingId, 'srv-finding-1');
    expect(row.syncStatus, 'synced');
    expect(row.handlingStatus, 'resolved');
    expect(row.resolutionNote, 'Kunci diganti');
    expect(row.resolvedAt, matcher.isNotNull);
  });

  test('ignores a patrol finding change without a local row', () async {
    final processor = SyncPullProcessor(database);
    await processor.apply([
      {
        'entity_type': 'patrol_finding',
        'entity_id': 'srv-finding-2',
        'operation': 'upsert',
        'payload': {
          'id': 'srv-finding-2',
          'client_finding_uuid': 'unknown-local',
        },
      },
    ]);

    expect(
      await database.patrolFindingsDao.getFinding('unknown-local'),
      matcher.isNull,
    );
  });

  test('applies schedule + assignment + route + shift changes', () async {
    final processor = SyncPullProcessor(database);

    await processor.apply([
      {
        'entity_type': 'building',
        'entity_id': 'building-2',
        'operation': 'upsert',
        'payload': {'id': 'building-2', 'code': 'B2', 'name': 'B2'},
      },
      {
        'entity_type': 'shift',
        'entity_id': 'shift-1',
        'operation': 'upsert',
        'payload': {
          'id': 'shift-1',
          'code': 'P',
          'name': 'Pagi',
          'starts_at': '08:00',
          'ends_at': '16:00',
        },
      },
      {
        'entity_type': 'route',
        'entity_id': 'route-1',
        'operation': 'upsert',
        'payload': {
          'id': 'route-1',
          'code': 'R1',
          'name': 'Rute 1',
          'sequence_mode': 'flexible',
          'version': 3,
          'selfie_min': 1,
          'created_by_user_id': 'supervisor-1',
        },
      },
      {
        'entity_type': 'schedule',
        'entity_id': 'schedule-1',
        'operation': 'upsert',
        'payload': {
          'id': 'schedule-1',
          'shift_id': 'shift-1',
          'duty_date': '2026-12-07T00:00:00.000Z',
          'starts_at': '2026-12-07T08:00:00.000Z',
          'ends_at': '2026-12-07T16:00:00.000Z',
          'early_start_minutes': 15,
          'late_grace_minutes': 10,
          'status': 'published',
          'created_by_user_id': 'supervisor-1',
          'version': 2,
        },
      },
      {
        'entity_type': 'assignment',
        'entity_id': 'assignment-1',
        'operation': 'upsert',
        'payload': {
          'id': 'assignment-1',
          'schedule_id': 'schedule-1',
          'guard_user_id': 'guard-1',
          'route_id': 'route-1',
          'window_start_at': '2026-12-07T08:00:00.000Z',
          'window_end_at': '2026-12-07T16:00:00.000Z',
          'expected_patrol_count': 2,
          'status': 'active',
        },
      },
      {
        'entity_type': 'patrol_route_checkpoint',
        'entity_id': 'route-checkpoint-1',
        'operation': 'upsert',
        'payload': {
          'id': 'route-checkpoint-1',
          'route_id': 'route-1',
          'checkpoint_id': 'checkpoint-1',
          'planned_order': 1,
          'is_required': true,
          'photo_required': true,
        },
      },
    ]);

    final schedule =
        await (database.select(database.schedules)
              ..where((t) => t.id.equals('schedule-1')))
            .getSingle();
    expect(schedule.status, 'published');
    expect(schedule.earlyStartMinutes, 15);
    expect(schedule.lateGraceMinutes, 10);
    expect(schedule.version, 2);

    final route =
        await (database.select(database.routes)
              ..where((t) => t.id.equals('route-1')))
            .getSingle();
    expect(route.sequenceMode, 'flexible');
    expect(route.version, 3);
    expect(route.selfieMin, 1);

    final assignment =
        await (database.select(database.assignments)
              ..where((t) => t.id.equals('assignment-1')))
            .getSingle();
    expect(assignment.expectedPatrolCount, 2);
    expect(assignment.status, 'active');
  });

  test('stores selfie eligibility per route from route checkpoint payloads',
      () async {
    final processor = SyncPullProcessor(database);

    await processor.apply(const [
      {
        'entity_type': 'route_checkpoint',
        'entity_id': 'rc-1',
        'operation': 'upsert',
        'payload': {
          'id': 'rc-1',
          'route_id': 'route-1',
          'checkpoint_id': 'checkpoint-1',
          'sequence_order': 1,
          'checkpoint': {
            'id': 'checkpoint-1',
            'selfie_eligible': true,
          },
        },
      },
      {
        'entity_type': 'route_checkpoint',
        'entity_id': 'rc-2',
        'operation': 'upsert',
        'payload': {
          'id': 'rc-2',
          'route_id': 'route-1',
          'checkpoint_id': 'checkpoint-2',
          'sequence_order': 2,
          'checkpoint': {
            'id': 'checkpoint-2',
            'selfie_eligible': false,
          },
        },
      },
    ]);

    final raw =
        await database.syncStateDao.getSyncState('selfie_eligible_route-1');
    expect(raw, isA<String>());
    expect((jsonDecode(raw!) as List), ['checkpoint-1']);
  });

  test('pull tidak menimpa sesi aktif yang masih punya outbox pending',
      () async {
    final processor = SyncPullProcessor(database);
    await database.into(database.routes).insert(RoutesCompanion.insert(
          id: 'route-1',
          code: 'R1',
          name: 'Route 1',
          sequenceMode: 'fixed',
          createdByUserId: 'admin',
          selfieChallenges: const Value('["cp-1"]'),
        ));
    await database.into(database.patrolSessions).insert(
          PatrolSessionsCompanion.insert(
            id: 'local-session-1',
            dutySessionId: 'duty-1',
            guardUserId: 'guard-1',
            assignmentId: 'assignment-1',
            routeId: 'route-1',
            routeVersionSnapshot: 1,
            sequenceModeSnapshot: 'fixed',
            status: 'active',
          ),
        );
    await database.syncStateDao.setSyncState(
      'patrol_id_map',
      '{"local-session-1":"server-1"}',
    );
    // Fill the queue so a plain "first 200 pending" scan would miss the
    // completion entry below.
    for (var i = 0; i < 200; i++) {
      await database.outboxDao.insertOutbox(OutboxCompanion.insert(
        id: 'ob-bulk-$i',
        eventType: 'patrol.checkpoint',
        payloadJson: '{"patrol_session_id":"other-session"}',
        idempotencyKey: 'idem-bulk-$i',
        status: const Value('pending'),
        attempts: const Value(0),
        createdAt:
            DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
      ));
    }
    await database.outboxDao.insertOutbox(OutboxCompanion.insert(
      id: 'ob-complete',
      eventType: 'patrol.complete',
      payloadJson: '{"patrol_session_id":"local-session-1"}',
      idempotencyKey: 'idem-complete',
      status: const Value('pending'),
      attempts: const Value(0),
      createdAt: DateTime.now().toUtc(),
    ));

    await processor.apply(const [
      {
        'entity_type': 'patrol_session',
        'entity_id': 'server-1',
        'operation': 'upsert',
        'payload': {
          'id': 'server-1',
          'route_id': 'route-1',
          'selfie_challenges': ['cp-9'],
        },
      },
    ]);

    final route = await (database.select(database.routes)
          ..where((t) => t.id.equals('route-1')))
        .getSingle();
    expect(route.selfieChallenges, '["cp-1"]');
  });

  test('assignment routes diganti dari payload dan dipertahankan bila tidak ada',
      () async {
    final processor = SyncPullProcessor(database);

    Map<String, dynamic> assignment(Object? routes) => {
          'entity_type': 'assignment',
          'entity_id': 'assignment-1',
          'operation': 'upsert',
          'payload': {
            'id': 'assignment-1',
            'schedule_id': 'schedule-1',
            'guard_user_id': 'guard-1',
            'route_id': 'route-1',
            'window_start_at': '2026-12-07T08:00:00.000Z',
            'window_end_at': '2026-12-07T16:00:00.000Z',
            'expected_patrol_count': 2,
            'status': 'assigned',
            if (routes != null) 'routes': routes,
          },
        };

    await processor.apply([
      assignment([
        {
          'route_id': 'route-1',
          'route_name': 'Rute Satu',
          'expected_patrol_count': 2,
          'sort_order': 0,
        },
        {
          'route_id': 'route-2',
          'route_name': 'Rute Dua',
          'expected_patrol_count': 1,
          'sort_order': 1,
        },
      ]),
    ]);

    var rows = await (database.select(database.assignmentRoutes)
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .get();
    expect(rows.map((row) => row.routeId), ['route-1', 'route-2']);
    expect(rows.first.expectedPatrolCount, 2);

    // Payload lama tanpa `routes` tidak menghapus rute lokal.
    await processor.apply([assignment(null)]);
    rows = await database.select(database.assignmentRoutes).get();
    expect(rows, hasLength(2));

    // Payload dengan daftar baru mengganti seluruh baris.
    await processor.apply([
      assignment([
        {
          'route_id': 'route-2',
          'route_name': 'Rute Dua Baru',
          'expected_patrol_count': 4,
        },
      ]),
    ]);
    rows = await database.select(database.assignmentRoutes).get();
    expect(rows, hasLength(1));
    expect(rows.single.routeId, 'route-2');
    expect(rows.single.routeName, 'Rute Dua Baru');
    expect(rows.single.expectedPatrolCount, 4);
  });

  Future<void> insertActiveSession(
    AppDatabase database,
    String id, {
    String assignmentId = 'assignment-1',
    String routeId = 'route-1',
    int runNumber = 2,
  }) async {
    await database.into(database.patrolSessions).insert(
          PatrolSessionsCompanion.insert(
            id: id,
            dutySessionId: 'duty-1',
            guardUserId: 'guard-1',
            assignmentId: assignmentId,
            routeId: routeId,
            routeVersionSnapshot: 1,
            runNumber: Value(runNumber),
            sequenceModeSnapshot: 'fixed',
            status: 'active',
          ),
        );
  }

  Map<String, dynamic> forceComplete(String serverId) => {
        'entity_type': 'patrol_session',
        'entity_id': serverId,
        'operation': 'upsert',
        'payload': {
          'id': serverId,
          'status': 'completed',
          'assignment_id': 'assignment-1',
          'route_id': 'route-1',
          'run_number': 2,
          'guard_user_id': 'guard-1',
        },
      };

  test('force-complete supervisor menutup sesi aktif yang termapping', () async {
    final processor = SyncPullProcessor(database);
    await insertActiveSession(database, 'local-1');
    await database.syncStateDao.setSyncState(
      'patrol_id_map',
      '{"local-1":"server-1"}',
    );

    await processor.apply([forceComplete('server-1')]);

    final session = await database.patrolSessionsDao.getPatrolSession('local-1');
    expect(session!.status, 'completed');
  });

  test('force-complete tetap menutup sesi aktif saat id map belum ada', () async {
    final processor = SyncPullProcessor(database);
    await insertActiveSession(database, 'local-1');

    await processor.apply([forceComplete('server-1')]);

    final session = await database.patrolSessionsDao.getPatrolSession('local-1');
    expect(session!.status, 'completed');
  });

  test('force-complete tidak gagal saat ada lebih dari satu sesi aktif', () async {
    final processor = SyncPullProcessor(database);
    await insertActiveSession(database, 'local-1');
    await insertActiveSession(database, 'local-2', routeId: 'route-2', runNumber: 3);
    await database.syncStateDao.setSyncState(
      'patrol_id_map',
      '{"local-2":"server-2"}',
    );

    await processor.apply([forceComplete('server-2')]);

    expect(
      (await database.patrolSessionsDao.getPatrolSession('local-1'))!.status,
      'active',
    );
    expect(
      (await database.patrolSessionsDao.getPatrolSession('local-2'))!.status,
      'completed',
    );
  });

  test('echo sesi tanpa status selesai tidak menimpa sesi lain', () async {
    final processor = SyncPullProcessor(database);
    await insertActiveSession(database, 'local-1');
    await insertActiveSession(database, 'local-2', routeId: 'route-2', runNumber: 3);
    await database.syncStateDao.setSyncState(
      'patrol_id_map',
      '{"local-1":"server-1"}',
    );

    await processor.apply([
      {
        'entity_type': 'patrol_session',
        'entity_id': 'server-1',
        'operation': 'upsert',
        'payload': {'id': 'server-1', 'status': 'in_progress', 'route_id': 'route-1'},
      },
    ]);

    expect(
      (await database.patrolSessionsDao.getPatrolSession('local-1'))!.status,
      'active',
    );
    expect(
      (await database.patrolSessionsDao.getPatrolSession('local-2'))!.status,
      'active',
    );
  });

  test('assignment selesai lokal tidak diturunkan oleh payload lama', () async {
    final processor = SyncPullProcessor(database);
    await database.into(database.assignments).insert(AssignmentsCompanion.insert(
          id: 'assignment-1',
          scheduleId: 'schedule-1',
          guardUserId: 'guard-1',
          routeId: 'route-1',
          windowStartAt: DateTime.utc(2026, 12, 7, 8),
          windowEndAt: DateTime.utc(2026, 12, 7, 16),
          status: 'completed',
        ));

    Map<String, dynamic> change(String status) => {
          'entity_type': 'assignment',
          'entity_id': 'assignment-1',
          'operation': 'upsert',
          'payload': {'id': 'assignment-1', 'status': status},
        };

    await processor.apply([change('assigned')]);
    expect(
      (await database.assignmentsDao.getAssignment('assignment-1'))!.status,
      'completed',
    );

    await processor.apply([change('cancelled')]);
    expect(
      (await database.assignmentsDao.getAssignment('assignment-1'))!.status,
      'cancelled',
    );
  });
}
