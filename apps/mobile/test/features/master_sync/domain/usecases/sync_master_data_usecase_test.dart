import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'package:secpat_mobile/core/database/app_database.dart'
    hide Incident, IncidentPriority;
import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';
import 'package:secpat_mobile/features/master_sync/data/datasources/master_sync_remote_datasource.dart';
import 'package:secpat_mobile/features/master_sync/data/repositories/master_sync_repository_impl.dart';
import 'package:secpat_mobile/features/master_sync/domain/usecases/sync_master_data_usecase.dart';
import 'package:secpat_mobile/features/sync/data/repositories/sync_pull_processor.dart';

class _FakeMasterSyncRemoteDataSource implements MasterSyncRemoteDataSource {
  Map<String, dynamic> bootstrap;
  List<IncidentPriority> priorities;
  bool failBootstrap = false;
  bool failPriorities = false;

  _FakeMasterSyncRemoteDataSource({
    required this.bootstrap,
    this.priorities = const [],
  });

  @override
  Future<Map<String, dynamic>> fetchBootstrap() async {
    if (failBootstrap) throw Exception('offline');
    return bootstrap;
  }

  @override
  Future<List<IncidentPriority>> fetchPriorities() async {
    if (failPriorities) throw Exception('priorities 404');
    return priorities;
  }
}

Map<String, dynamic> _bootstrapFixture() {
  return {
    'server_time': '2026-12-08T08:00:00Z',
    'offline_lease_hours': 24,
    'user': {
      'id': 'guard-1',
      'name': 'Guard One',
      'username': 'guard1',
      'role': 'guard',
      'status': 'active',
    },
    'assignments': [
      {
        'id': 'assignment-1',
        'schedule_id': 'schedule-1',
        'guard_user_id': 'guard-1',
        'route_id': 'route-1',
        'window_start_at': '2026-12-08T07:00:00Z',
        'window_end_at': '2026-12-08T15:00:00Z',
        'expected_patrol_count': 2,
        'status': 'active',
        'schedule': {
          'id': 'schedule-1',
          'shift_id': 'shift-1',
          'duty_date': '2026-12-08T00:00:00Z',
          'starts_at': '2026-12-08T08:00:00Z',
          'ends_at': '2026-12-08T16:00:00Z',
          'early_start_minutes': 30,
          'late_grace_minutes': 15,
          'status': 'published',
          'created_by_user_id': 'supervisor-1',
          'version': 1,
          'shift': {
            'id': 'shift-1',
            'code': 'PAGI',
            'name': 'Pagi',
            'starts_at': '08:00',
            'ends_at': '16:00',
          },
        },
      },
    ],
    'checkpoints': [
      {
        'id': 'cp-1',
        'zone_id': 'zone-1',
        'code': 'CP-1',
        'name': 'Gerbang Utama',
        'requires_photo': true,
        'latitude': -6.2,
        'longitude': 106.8,
        'gps_radius_m': 25,
        'is_active': true,
        'zone': {
          'id': 'zone-1',
          'building_id': 'building-1',
          'code': 'Z-1',
          'name': 'Zona A',
          'building': {
            'id': 'building-1',
            'code': 'B-1',
            'name': 'Gedung A',
          },
        },
      },
    ],
    'routes': [
      {
        'id': 'route-1',
        'code': 'R-1',
        'name': 'Rute Utama',
        'sequence_mode': 'fixed',
        'selfie_min': 1,
        'selfie_max': 0,
        'version': 3,
        'created_by_user_id': 'supervisor-1',
        'checkpoints': [
          {
            'id': 'rc-1',
            'route_id': 'route-1',
            'checkpoint_id': 'cp-1',
            'sequence_order': 1,
            'is_required': true,
            'photo_required': true,
          },
        ],
      },
    ],
    'qr_keys': [
      {
        'key_id': 'key-1',
        'algorithm': 'Ed25519',
        'public_key':
            '-----BEGIN PUBLIC KEY-----\nAAAA\n-----END PUBLIC KEY-----',
        'valid_from': '2026-12-01T00:00:00Z',
        'valid_until': '2027-12-01T00:00:00Z',
      },
    ],
    'initial_change_cursor': 42,
  };
}

void main() {
  late AppDatabase database;
  late _FakeMasterSyncRemoteDataSource remote;
  late SyncMasterDataUseCase syncMasterData;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    database = AppDatabase.forTesting();
    remote = _FakeMasterSyncRemoteDataSource(
      bootstrap: _bootstrapFixture(),
      priorities: [
        IncidentPriority(
          id: 'priority-urgent',
          code: 'urgent',
          name: 'Urgent',
          color: '#FF0000',
          sortOrder: 1,
          createdAt: DateTime.utc(2026, 12, 1),
        ),
        IncidentPriority(
          id: 'priority-normal',
          code: 'normal',
          name: 'Normal',
          color: '#00AA00',
          sortOrder: 2,
          createdAt: DateTime.utc(2026, 12, 1),
        ),
      ],
    );
    syncMasterData = SyncMasterDataUseCase(
      MasterSyncRepositoryImpl(
        remote,
        database,
        SyncPullProcessor(database),
      ),
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('bootstrap dipetakan ke tabel master lokal', () async {
    await syncMasterData();

    final checkpoints = await database.select(database.checkpoints).get();
    expect(checkpoints, hasLength(1));
    expect(checkpoints.single.id, 'cp-1');
    expect(checkpoints.single.code, 'CP-1');
    expect(checkpoints.single.zoneId, 'zone-1');
    expect(checkpoints.single.requiresPhoto, isTrue);

    final buildings = await database.select(database.buildings).get();
    expect(buildings.single.name, 'Gedung A');

    final zones = await database.select(database.zones).get();
    expect(zones.single.buildingId, 'building-1');

    final routes = await database.select(database.routes).get();
    expect(routes.single.name, 'Rute Utama');
    expect(routes.single.sequenceMode, 'fixed');
    expect(routes.single.version, 3);

    final routeCheckpoints =
        await database.select(database.routeCheckpoints).get();
    expect(routeCheckpoints.single.checkpointId, 'cp-1');
    expect(routeCheckpoints.single.sequenceOrder, 1);

    final shifts = await database.select(database.shifts).get();
    expect(shifts.single.code, 'PAGI');

    final schedules = await database.select(database.schedules).get();
    expect(schedules.single.shiftId, 'shift-1');
    expect(schedules.single.status, 'published');
    expect(schedules.single.earlyStartMinutes, 30);

    final assignments = await database.select(database.assignments).get();
    expect(assignments.single.id, 'assignment-1');
    expect(assignments.single.guardUserId, 'guard-1');
    expect(assignments.single.expectedPatrolCount, 2);

    final keys = await database.select(database.qrSigningKeys).get();
    expect(keys.single.id, 'key-1');
    expect(keys.single.algorithm, 'Ed25519');
    expect(
      keys.single.notAfter.toUtc(),
      DateTime.parse('2027-12-01T00:00:00Z'),
    );

    final priorities =
        await database.select(database.incidentPriorities).get();
    expect(priorities, hasLength(2));
    expect(
      priorities.map((p) => p.code).toSet(),
      {'urgent', 'normal'},
    );

    final cursor = await database.syncStateDao.getSyncState('last_pull_cursor');
    expect(cursor, '42');
  });

  test('bootstrap gagal: error diteruskan dan data lokal tidak berubah',
      () async {
    remote.failBootstrap = true;

    await expectLater(syncMasterData(), throwsException);

    expect(await database.select(database.checkpoints).get(), isEmpty);
    expect(await database.select(database.routes).get(), isEmpty);
    expect(await database.select(database.assignments).get(), isEmpty);
  });

  test('priorities gagal tidak menggagalkan sync master', () async {
    remote.failPriorities = true;

    await syncMasterData();

    expect(await database.select(database.checkpoints).get(), hasLength(1));
    expect(await database.select(database.incidentPriorities).get(), isEmpty);
  });
}
