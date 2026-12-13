import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/features/map/data/site_map_repository.dart';
import 'package:secpat_mobile/features/map/domain/map_models.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_event.dart' as patrol;
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart' as patrol;
import 'package:secpat_mobile/features/patrol/domain/entities/route_checkpoint.dart' as patrol;
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_state.dart';

late final String _tvriJson =
    File('assets/map/tvri_jateng_site.json').readAsStringSync();
late final String _demoJson =
    File('assets/map/demo_utama_site.json').readAsStringSync();

Position _position(double latitude, double longitude) => Position(
      latitude: latitude,
      longitude: longitude,
      timestamp: DateTime.utc(2026, 12, 12),
      accuracy: 5,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );

patrol.PatrolSession _session() => const patrol.PatrolSession(
      id: 'ps-1',
      dutySessionId: 'ds-1',
      guardUserId: 'g1',
      assignmentId: 'as-1',
      routeId: 'route-1',
      routeVersionSnapshot: 1,
      runNumber: 1,
      sequenceModeSnapshot: 'fixed',
      status: 'active',
    );

patrol.PatrolEvent _event(String checkpointId) => patrol.PatrolEvent(
      id: 'ev-$checkpointId',
      patrolSessionId: 'ps-1',
      checkpointId: checkpointId,
      guardUserId: 'g1',
      sequenceNumber: 1,
      scannedAtDevice: DateTime.utc(2026, 12, 12),
      photoRequired: false,
      status: 'pending',
      idempotencyKey: 'idem-$checkpointId',
    );

PatrolActive _activePatrol() => PatrolActive(
      patrolSession: _session(),
      routeCheckpoints: const [
        patrol.RouteCheckpoint(
          id: 'rc-1',
          routeId: 'route-1',
          checkpointId: 'cp-lobby',
          sequenceOrder: 1,
          isRequired: true,
          photoRequired: false,
        ),
        patrol.RouteCheckpoint(
          id: 'rc-2',
          routeId: 'route-1',
          checkpointId: 'cp-pintu',
          sequenceOrder: 2,
          isRequired: true,
          photoRequired: false,
        ),
      ],
      completedEvents: [_event('cp-lobby')],
    );

Future<void> _seedDemoMaster(AppDatabase db) async {
  await db.into(db.buildings).insert(
        BuildingsCompanion.insert(id: 'b1', code: 'BLD-UTAMA', name: 'Gedung Utama'),
      );
  await db.into(db.zones).insert(
        ZonesCompanion.insert(
          id: 'z1',
          buildingId: 'b1',
          code: 'UTAMA-L1',
          name: 'Lantai 1',
        ),
      );
  await db.into(db.zones).insert(
        ZonesCompanion.insert(
          id: 'z-orphan',
          buildingId: 'b-missing',
          code: 'ORPHAN',
          name: 'Zona Tanpa Gedung',
        ),
      );
  await db.into(db.checkpoints).insert(
        CheckpointsCompanion.insert(
          id: 'cp-lobby',
          zoneId: 'z1',
          code: 'CP-U1-LOBBY',
          name: 'Lobby Utama',
        ),
      );
  await db.into(db.checkpoints).insert(
        CheckpointsCompanion.insert(
          id: 'cp-pintu',
          zoneId: 'z1',
          code: 'CP-U1-PINTU',
          name: 'Pintu Masuk Utama',
        ),
      );
  await db.into(db.checkpoints).insert(
        CheckpointsCompanion.insert(
          id: 'cp-orphan',
          zoneId: 'z-orphan',
          code: 'CP-ORPHAN',
          name: 'Pos Tanpa Peta',
        ),
      );
  await db.into(db.incidentPriorities).insert(
        IncidentPrioritiesCompanion.insert(
          id: 'p-urgent',
          code: 'urgent',
          name: 'Darurat',
          sortOrder: 1,
        ),
      );
  await db.into(db.incidentPriorities).insert(
        IncidentPrioritiesCompanion.insert(
          id: 'p-normal',
          code: 'normal',
          name: 'Normal',
          sortOrder: 2,
        ),
      );
  await db.into(db.incidents).insert(
        IncidentsCompanion.insert(
          id: 'i-open',
          title: 'Lampu mati',
          description: 'Lampu koridor mati',
          status: 'submitted',
          reporterUserId: 'g1',
          priorityId: const Value('p-urgent'),
          checkpointId: const Value('cp-lobby'),
        ),
      );
  await db.into(db.incidents).insert(
        IncidentsCompanion.insert(
          id: 'i-resolved',
          title: 'Sudah selesai',
          description: 'Sudah ditangani',
          status: 'resolved',
          reporterUserId: 'g1',
          priorityId: const Value('p-normal'),
        ),
      );
}

void main() {
  late AppDatabase db;
  late SiteMapRepository repo;

  setUp(() async {
    db = AppDatabase.forTesting();
    repo = SiteMapRepository(
      db,
      jsonLoader: () async => [_tvriJson, _demoJson],
    );
    await _seedDemoMaster(db);
  });

  tearDown(() => db.close());

  test('layout seeder memilih demo-utama', () async {
    expect((await repo.layout()).id, 'demo-utama');
  });

  test('load menaruh checkpoint ber-anchor dan menandai sisanya', () async {
    final snapshot = await repo.load(patrolState: null, guardUserId: 'g1');

    expect(
      snapshot.placements.where((p) => p.type == MapMarkerType.checkpoint).length,
      2,
    );
    expect(
      snapshot.unplaced
          .where((u) => u.type == MapMarkerType.checkpoint)
          .single
          .id,
      'cp-orphan',
    );
  });

  test('round aktif memberi next + done dan total wajib', () async {
    final snapshot = await repo.load(patrolState: _activePatrol(), guardUserId: 'g1');

    expect(snapshot.hasActiveRound, isTrue);
    expect(snapshot.totalCheckpoints, 2);
    expect(snapshot.nextPlacement?.id, 'cp-pintu');
    expect(snapshot.nextPlacement?.isNext, isTrue);
    expect(snapshot.doneCount, 1);
  });

  test('insiden terbuka masuk snapshot, resolved tidak', () async {
    final snapshot = await repo.load(patrolState: null, guardUserId: 'g1');

    final incidents = snapshot.placements
        .where((p) => p.type == MapMarkerType.incident)
        .toList();
    expect(incidents.single.id, 'i-open');
    expect(incidents.single.isUrgent, isTrue);
    expect(snapshot.unplaced.any((u) => u.id == 'i-resolved'), isFalse);
  });

  test('guardPositions meneruskan stream injeksi', () async {
    final controller = StreamController<Position>();
    final injected = SiteMapRepository(
      db,
      jsonLoader: () async => [_demoJson],
      positions: () => controller.stream,
    );

    final first = injected.guardPositions().first;
    controller.add(_position(1, 2));

    expect((await first).latitude, 1);
    await controller.close();
  });
}
