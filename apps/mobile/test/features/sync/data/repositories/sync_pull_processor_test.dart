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
}
