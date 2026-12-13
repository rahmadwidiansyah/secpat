import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/features/sync/data/bootstrap_changes.dart';
import 'package:secpat_mobile/features/sync/data/repositories/sync_pull_processor.dart';

void main() {
  late AppDatabase database;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() async {
    database = AppDatabase.forTesting();
    await database.into(database.buildings).insert(
          BuildingsCompanion.insert(id: 'b1', code: 'B1', name: 'Gedung 1'),
        );
    await database.into(database.zones).insert(
          ZonesCompanion.insert(
            id: 'z1',
            buildingId: 'b1',
            code: 'Z1',
            name: 'Zona 1',
          ),
        );
  });

  tearDown(() => database.close());

  test('menerapkan lantai dan ruangan dari payload bootstrap', () async {
    final changes = bootstrapToChanges({
      'floors': [
        {
          'id': 'f1',
          'building_id': 'b1',
          'floor_code': 'L1',
          'floor_number': 1,
          'name': 'Lantai 1',
          'verification_status': 'verified',
          'is_active': true,
        },
      ],
      'rooms': [
        {
          'id': 'r1',
          'floor_id': 'f1',
          'room_code': 'TU',
          'name': 'Tata Usaha',
          'aliases': ['TU', 'Tata Usaha'],
          'area_m2': 12.5,
        },
      ],
    });

    await SyncPullProcessor(database).apply(changes);

    final floors = await database.buildingDirectoryDao.getFloorsByBuilding('b1');
    expect(floors.single.name, 'Lantai 1');
    expect(floors.single.verificationStatus, 'verified');

    final rooms = await database.buildingDirectoryDao.getRoomsByFloor('f1');
    expect(rooms.single.roomCode, 'TU');
    expect(jsonDecode(rooms.single.aliases), contains('Tata Usaha'));
    expect(rooms.single.areaM2, 12.5);
  });

  test('bootstrap menerapkan bangunan, lantai, ruangan sebelum checkpoint', () {
    final changes = bootstrapToChanges({
      'checkpoints': [
        {
          'id': 'cp1',
          'code': 'CP1',
          'name': 'Checkpoint',
          'room_id': 'r1',
          'zone': {
            'id': 'z1',
            'building_id': 'b1',
            'building': {'id': 'b1', 'code': 'B1', 'name': 'Gedung 1'},
          },
        },
      ],
      'floors': [
        {
          'id': 'f1',
          'building_id': 'b1',
          'floor_code': 'L1',
          'floor_number': 1,
          'name': 'Lantai 1',
        },
      ],
      'rooms': [
        {'id': 'r1', 'floor_id': 'f1', 'room_code': 'R1', 'name': 'Ruang 1'},
      ],
    });

    int indexOf(String type) =>
        changes.indexWhere((change) => change['entity_type'] == type);

    expect(indexOf('building'), lessThan(indexOf('zone')));
    expect(indexOf('zone'), lessThan(indexOf('floor')));
    expect(indexOf('floor'), lessThan(indexOf('room')));
    expect(indexOf('room'), lessThan(indexOf('checkpoint')));
  });

  test('room_id checkpoint ikut tersinkron', () async {
    await SyncPullProcessor(database).apply(const [
      {
        'entity_type': 'checkpoint',
        'entity_id': 'cp1',
        'operation': 'upsert',
        'payload': {
          'id': 'cp1',
          'zone_id': 'z1',
          'room_id': 'r1',
          'code': 'CP1',
          'name': 'Checkpoint 1',
        },
      },
    ]);

    final checkpoint = await database.checkpointsDao.getCheckpoint('cp1');
    expect(checkpoint?.roomId, 'r1');
  });

  test('delete lantai dan ruangan diterapkan', () async {
    final processor = SyncPullProcessor(database);
    await processor.apply(const [
      {
        'entity_type': 'floor',
        'entity_id': 'f1',
        'operation': 'upsert',
        'payload': {
          'id': 'f1',
          'building_id': 'b1',
          'floor_code': 'L1',
          'floor_number': 1,
          'name': 'Lantai 1',
        },
      },
      {
        'entity_type': 'room',
        'entity_id': 'r1',
        'operation': 'upsert',
        'payload': {
          'id': 'r1',
          'floor_id': 'f1',
          'room_code': 'TU',
          'name': 'Tata Usaha',
        },
      },
    ]);

    await processor.apply(const [
      {
        'entity_type': 'room',
        'entity_id': 'r1',
        'operation': 'delete',
        'payload': {},
      },
      {
        'entity_type': 'floor',
        'entity_id': 'f1',
        'operation': 'delete',
        'payload': {},
      },
    ]);

    expect(await database.buildingDirectoryDao.getRoomsByFloor('f1'), isEmpty);
    expect(await database.buildingDirectoryDao.getFloorsByBuilding('b1'), isEmpty);
  });
}
