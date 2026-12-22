import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/core/sync/local_sequence_generator.dart';
import 'package:secpat_mobile/features/patrol/data/datasources/patrol_local_datasource.dart';
import 'package:secpat_mobile/features/patrol/data/datasources/patrol_remote_datasource.dart';
import 'package:secpat_mobile/features/patrol/data/repositories/patrol_repository_impl.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/checklist_item.dart';

class _MockPatrolRemoteDataSource extends Mock
    implements PatrolRemoteDataSource {}

void main() {
  late AppDatabase db;
  late PatrolRepositoryImpl repository;

  setUp(() {
    db = AppDatabase.forTesting();
    repository = PatrolRepositoryImpl(
      PatrolLocalDataSourceImpl(
        db.patrolSessionsDao,
        db.patrolEventsDao,
        db.checkpointsDao,
        db.routesDao,
        db.routeCheckpointsDao,
        patrolFindingsDao: db.patrolFindingsDao,
      ),
      _MockPatrolRemoteDataSource(),
      db.outboxDao,
      LocalSequenceGenerator(db.syncStateDao),
      mediaAssetsDao: db.mediaAssetsDao,
      outboxUploadsDao: db.outboxUploadsDao,
      syncStateDao: db.syncStateDao,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('start patrol menyimpan rencana selfie dan mengirimnya di outbox',
      () async {
    await db.into(db.routes).insert(RoutesCompanion.insert(
          id: 'route-1',
          code: 'R1',
          name: 'Rute 1',
          sequenceMode: 'fixed',
          createdByUserId: 'user-1',
          selfieMin: const Value(1),
          selfieMax: const Value(1),
        ));
    await db.syncStateDao.setSyncState(
      'selfie_eligible_route-1',
      jsonEncode(['cp-1', 'cp-2']),
    );

    await repository.startPatrolSession(
      dutySessionId: 'duty-1',
      guardUserId: 'user-1',
      assignmentId: 'assignment-1',
      routeId: 'route-1',
      routeVersion: 1,
      sequenceMode: 'fixed',
    );

    final route = await db.routesDao.getRoute('route-1');
    final plan = jsonDecode(route!.selfieChallenges) as List;
    expect(plan, hasLength(1));
    expect(['cp-1', 'cp-2'], contains(plan.single));

    final outbox = await db.select(db.outbox).get();
    expect(outbox.single.eventType, 'patrol.start');
    expect(outbox.single.payloadJson, contains('"selfie_challenges"'));
  });

  test('enqueues patrol.checkpoint with photo_sha256 and idempotency_key',
      () async {
    final event = await repository.recordPatrolEvent(
      patrolSessionId: 'ps-1',
      checkpointId: 'cp-1',
      guardUserId: 'user-1',
      sequenceNumber: 1,
      scannedAt: DateTime.utc(2026, 12, 7, 12),
      photoRequired: true,
      photoPath: '/data/secpat/media/photo.jpg',
      photoSha256: 'abc123',
      photoFileSize: 4096,
    );

    final outbox = await db.select(db.outbox).get();
    expect(outbox, hasLength(1));
    expect(outbox.single.eventType, 'patrol.checkpoint');
    expect(outbox.single.payloadJson, contains('"photo_sha256":"abc123"'));
    expect(outbox.single.payloadJson, contains('"idempotency_key"'));
    expect(outbox.single.idempotencyKey, isNotEmpty);
    expect(outbox.single.idempotencyKey, event.idempotencyKey);

    final events = await db.select(db.patrolEvents).get();
    expect(events.single.eventType, 'checkpoint');
    expect(events.single.photoPath, '/data/secpat/media/photo.jpg');
    expect(events.single.photoSha256, 'abc123');

    final assets = await db.select(db.mediaAssets).get();
    expect(assets, hasLength(1));
    expect(assets.single.patrolEventId, event.id);
    expect(assets.single.attachmentType, 'photo');
    expect(assets.single.filePath, '/data/secpat/media/photo.jpg');
    expect(assets.single.sha256, 'abc123');
    expect(assets.single.fileSize, 4096);
  });

  test('meneruskan dwell_seconds ke outbox', () async {
    await repository.recordPatrolEvent(
      patrolSessionId: 'ps-1',
      checkpointId: 'cp-1',
      guardUserId: 'user-1',
      sequenceNumber: 1,
      scannedAt: DateTime.utc(2026, 12, 7, 12),
      photoRequired: false,
      dwellSeconds: 31,
    );

    final outbox = await db.select(db.outbox).get();
    expect(outbox.single.payloadJson, contains('"dwell_seconds":31'));
  });

  test('writes evidence exception status and reasons to the outbox', () async {    await repository.recordPatrolEvent(
      patrolSessionId: 'ps-1',
      checkpointId: 'cp-1',
      guardUserId: 'user-1',
      sequenceNumber: 1,
      scannedAt: DateTime.utc(2026, 12, 7, 12),
      photoRequired: true,
      photoUnavailableReason: 'Kamera perangkat rusak',
      selfieUnavailableReason: 'Kamera depan tidak berfungsi',
    );

    final outbox = await db.select(db.outbox).get();
    expect(outbox.single.payloadJson, contains('"photo_status":"unavailable"'));
    expect(outbox.single.payloadJson,
        contains('"photo_unavailable_reason":"Kamera perangkat rusak"'));
    expect(outbox.single.payloadJson, contains('"selfie_status":"unavailable"'));
    expect(outbox.single.payloadJson,
        contains('"selfie_unavailable_reason":"Kamera depan tidak berfungsi"'));
  });

  test('writes captured status when a photo is present', () async {
    await repository.recordPatrolEvent(
      patrolSessionId: 'ps-1',
      checkpointId: 'cp-1',
      guardUserId: 'user-1',
      sequenceNumber: 1,
      scannedAt: DateTime.utc(2026, 12, 7, 12),
      photoRequired: true,
      photoPath: '/data/secpat/media/photo.jpg',
      photoSha256: 'abc123',
      photoFileSize: 4096,
    );

    final outbox = await db.select(db.outbox).get();
    expect(outbox.single.payloadJson, contains('"photo_status":"captured"'));
  });

  test('inserts a selfie media asset linked to the patrol event', () async {    final event = await repository.recordPatrolEvent(
      patrolSessionId: 'ps-1',
      checkpointId: 'cp-1',
      guardUserId: 'user-1',
      sequenceNumber: 1,
      scannedAt: DateTime.utc(2026, 12, 7, 12),
      photoRequired: false,
      selfiePath: '/data/secpat/selfies/selfie.jpg',
      selfieSha256: 'def456',
      selfieFileSize: 2048,
    );

    final assets = await db.select(db.mediaAssets).get();
    expect(assets, hasLength(1));
    expect(assets.single.patrolEventId, event.id);
    expect(assets.single.attachmentType, 'selfie');
    expect(assets.single.sha256, 'def456');

    final outbox = await db.select(db.outbox).get();
    expect(outbox.single.payloadJson, contains('"selfie_sha256":"def456"'));
  });

  test('enqueues patrol.checklist with its results', () async {
    await repository.recordChecklistResults(
      patrolSessionId: 'ps-1',
      checkpointId: 'cp-1',
      results: const [
        ChecklistResult(
          itemKey: 'pintu',
          label: 'Kondisi pintu',
          result: 'fail',
          note: 'Kunci rusak',
          urgency: 'medium',
        ),
      ],
      checkedAt: DateTime.utc(2026, 12, 7, 12),
    );

    final outbox = await db.select(db.outbox).get();
    expect(outbox, hasLength(1));
    expect(outbox.single.eventType, 'patrol.checklist');
    expect(outbox.single.payloadJson, contains('"item_key":"pintu"'));
    expect(outbox.single.payloadJson, contains('"result":"fail"'));
    expect(outbox.single.payloadJson, contains('"note":"Kunci rusak"'));
    expect(outbox.single.payloadJson, contains('"patrol_session_id":"ps-1"'));
  });

  test('enqueues an upload for every extra photo', () async {
    await repository.recordPatrolEvent(
      patrolSessionId: 'ps-1',
      checkpointId: 'cp-1',
      guardUserId: 'user-1',
      sequenceNumber: 1,
      scannedAt: DateTime.utc(2026, 12, 7, 12),
      photoRequired: true,
      photoPath: '/photo-1.jpg',
      photoSha256: 'aaa',
      photoFileSize: 10,
      extraPhotos: const [
        CapturedPhoto(path: '/photo-2.jpg', sha256: 'bbb', fileSize: 20),
        CapturedPhoto(path: '/photo-3.jpg', sha256: 'ccc', fileSize: 30),
      ],
    );

    final assets = await db.select(db.mediaAssets).get();
    expect(assets, hasLength(3));
    expect(assets.map((asset) => asset.attachmentType).toSet(), {'photo'});

    final uploads = await db.select(db.outboxUploads).get();
    expect(uploads, hasLength(3));

    final outbox = await db.select(db.outbox).get();
    expect(outbox.single.payloadJson, contains('photo_media_asset_ids'));
  });

  test('menyimpan temuan manual terbuka beserta media dan outbox', () async {
    final finding = await repository.recordFinding(
      patrolSessionId: 'ps-1',
      checkpointId: 'cp-1',
      note: 'Jendela rusak',
      urgency: 'high',
      handlingStatus: 'open',
      occurredAt: DateTime.utc(2026, 12, 7, 12),
      photos: const [
        CapturedPhoto(path: '/photo-1.jpg', sha256: 'aaa', fileSize: 10),
      ],
    );

    final rows = await db.select(db.patrolFindings).get();
    expect(rows, hasLength(1));
    expect(rows.single.id, finding.id);
    expect(rows.single.source, 'manual');
    expect(rows.single.handlingStatus, 'open');
    expect(rows.single.checkpointId, 'cp-1');

    final assets = await db.select(db.mediaAssets).get();
    expect(assets, hasLength(1));
    expect(assets.single.attachmentType, 'finding_photo');
    expect(assets.single.patrolFindingId, finding.id);
    expect(assets.single.patrolEventId, isNull);

    final uploads = await db.select(db.outboxUploads).get();
    expect(uploads, hasLength(1));
    expect(uploads.single.mediaAssetId, assets.single.id);

    final outbox = await db.select(db.outbox).get();
    expect(outbox, hasLength(1));
    expect(outbox.single.eventType, 'patrol.finding_created');
    expect(outbox.single.idempotencyKey, finding.id);
    final payload = jsonDecode(outbox.single.payloadJson) as Map;
    expect(payload['finding_id'], finding.id);
    expect(payload['patrol_session_id'], 'ps-1');
    expect(payload['urgency'], 'high');
    expect(payload['handling_status'], 'open');
    expect(payload['photo_media_ids'], [assets.single.id]);
  });

  test('temuan langsung selesai wajib punya catatan penyelesaian', () async {
    await expectLater(
      repository.recordFinding(
        patrolSessionId: 'ps-1',
        note: 'Lampu mati',
        urgency: 'low',
        handlingStatus: 'resolved',
        occurredAt: DateTime.utc(2026, 12, 7, 12),
      ),
      throwsA(predicate((error) =>
          error.toString().contains('RESOLUTION_NOTE_REQUIRED'))),
    );
    expect(await db.select(db.patrolFindings).get(), isEmpty);
    expect(await db.select(db.outbox).get(), isEmpty);
  });

  test('temuan selesai menyimpan catatan dan foto sesudahnya', () async {
    final finding = await repository.recordFinding(
      patrolSessionId: 'ps-1',
      note: 'Lampu mati',
      urgency: 'low',
      handlingStatus: 'resolved',
      resolutionNote: 'Lampu diganti',
      occurredAt: DateTime.utc(2026, 12, 7, 12),
      resolutionPhotos: const [
        CapturedPhoto(path: '/after.jpg', sha256: 'bbb', fileSize: 20),
      ],
    );

    final row = await db.patrolFindingsDao.getFinding(finding.id);
    expect(row!.handlingStatus, 'resolved');
    expect(row.resolutionNote, 'Lampu diganti');
    expect(row.resolvedAt, isNotNull);

    final assets = await db.select(db.mediaAssets).get();
    expect(assets.single.attachmentType, 'finding_resolution_photo');
    expect(assets.single.patrolFindingId, finding.id);

    final payload =
        jsonDecode((await db.select(db.outbox).get()).single.payloadJson)
            as Map;
    expect(payload['resolution_note'], 'Lampu diganti');
    expect(payload['resolution_photo_media_ids'], [assets.single.id]);
  });

  test('checklist gagal menyimpan temuan dengan metadata dan media', () async {
    await repository.recordChecklistResults(
      patrolSessionId: 'ps-1',
      checkpointId: 'cp-1',
      results: [
        ChecklistResult(
          itemKey: 'pintu',
          label: 'Kondisi pintu',
          result: 'fail',
          note: 'Kunci rusak',
          urgency: 'medium',
          handlingStatus: 'resolved',
          resolutionNote: 'Kunci diamankan',
          photos: const [
            CapturedPhoto(path: '/finding.jpg', sha256: 'ccc', fileSize: 30),
          ],
        ),
      ],
      checkedAt: DateTime.utc(2026, 12, 7, 12),
    );

    final rows = await db.select(db.patrolFindings).get();
    expect(rows, hasLength(1));
    expect(rows.single.source, 'checklist');
    expect(rows.single.urgency, 'medium');
    expect(rows.single.handlingStatus, 'resolved');

    final assets = await db.select(db.mediaAssets).get();
    expect(assets.single.attachmentType, 'finding_photo');
    expect(assets.single.patrolFindingId, rows.single.id);

    final payload =
        jsonDecode((await db.select(db.outbox).get()).single.payloadJson)
            as Map;
    final result = (payload['results'] as List).single as Map;
    expect(result['finding_id'], rows.single.id);
    expect(result['urgency'], 'medium');
    expect(result['handling_status'], 'resolved');
    expect(result['resolution_note'], 'Kunci diamankan');
    expect(result['photo_media_ids'], [assets.single.id]);
  });

  test('checklist terbuka menolak catatan dan foto penyelesaian', () async {
    await expectLater(
      repository.recordChecklistResults(
        patrolSessionId: 'ps-1',
        checkpointId: 'cp-1',
        results: const [
          ChecklistResult(
            itemKey: 'pintu',
            label: 'Kondisi pintu',
            result: 'fail',
            note: 'Kunci rusak',
            urgency: 'low',
            resolutionNote: 'Sudah diperbaiki',
          ),
        ],
        checkedAt: DateTime.utc(2026, 12, 7, 12),
      ),
      throwsA(predicate(
          (error) => error.toString().contains('RESOLUTION_NOTE_NOT_ALLOWED'))),
    );

    await expectLater(
      repository.recordChecklistResults(
        patrolSessionId: 'ps-1',
        checkpointId: 'cp-1',
        results: const [
          ChecklistResult(
            itemKey: 'pintu',
            label: 'Kondisi pintu',
            result: 'fail',
            note: 'Kunci rusak',
            urgency: 'low',
            resolutionPhotos: [
              CapturedPhoto(path: '/after.jpg', sha256: 'ddd', fileSize: 5),
            ],
          ),
        ],
        checkedAt: DateTime.utc(2026, 12, 7, 12),
      ),
      throwsA(predicate((error) =>
          error.toString().contains('RESOLUTION_PHOTO_NOT_ALLOWED'))),
    );

    expect(await db.select(db.patrolFindings).get(), isEmpty);
    expect(await db.select(db.outbox).get(), isEmpty);
  });

  test('checklist lulus tidak membuat temuan', () async {
    await repository.recordChecklistResults(
      patrolSessionId: 'ps-1',
      checkpointId: 'cp-1',
      results: const [
        ChecklistResult(itemKey: 'pintu', label: 'Kondisi pintu', result: 'pass'),
      ],
      checkedAt: DateTime.utc(2026, 12, 7, 12),
    );

    expect(await db.select(db.patrolFindings).get(), isEmpty);
    expect(await db.select(db.mediaAssets).get(), isEmpty);
    final payload =
        jsonDecode((await db.select(db.outbox).get()).single.payloadJson)
            as Map;
    final result = (payload['results'] as List).single as Map;
    expect(result.containsKey('finding_id'), isFalse);
  });

  test('nomor putaran dihitung per rute dalam satu sesi tugas', () async {
    final first = await repository.startPatrolSession(
      dutySessionId: 'duty-1',
      guardUserId: 'user-1',
      assignmentId: 'assignment-1',
      routeId: 'route-1',
      routeVersion: 1,
      sequenceMode: 'fixed',
    );
    expect(first.runNumber, 1);
    await repository.completePatrolSession(first.id);

    final second = await repository.startPatrolSession(
      dutySessionId: 'duty-1',
      guardUserId: 'user-1',
      assignmentId: 'assignment-1',
      routeId: 'route-1',
      routeVersion: 1,
      sequenceMode: 'fixed',
    );
    expect(second.runNumber, 2);
    await repository.completePatrolSession(second.id);

    final otherRoute = await repository.startPatrolSession(
      dutySessionId: 'duty-1',
      guardUserId: 'user-1',
      assignmentId: 'assignment-1',
      routeId: 'route-2',
      routeVersion: 1,
      sequenceMode: 'fixed',
    );
    expect(otherRoute.runNumber, 1);
  });

  test('satu patroli berjalan dalam satu waktu', () async {
    await repository.startPatrolSession(
      dutySessionId: 'duty-1',
      guardUserId: 'user-1',
      assignmentId: 'assignment-1',
      routeId: 'route-1',
      routeVersion: 1,
      sequenceMode: 'fixed',
    );

    await expectLater(
      repository.startPatrolSession(
        dutySessionId: 'duty-1',
        guardUserId: 'user-1',
        assignmentId: 'assignment-1',
        routeId: 'route-2',
        routeVersion: 1,
        sequenceMode: 'fixed',
      ),
      throwsA(
        predicate((error) => error.toString().contains('PATROL_IN_PROGRESS')),
      ),
    );

    final sessions = await db.select(db.patrolSessions).get();
    expect(sessions, hasLength(1));
    expect(sessions.single.routeId, 'route-1');
  });

  test('patroli ditolak saat duty belum diterima server', () async {
    final pendingRepository = PatrolRepositoryImpl(
      PatrolLocalDataSourceImpl(
        db.patrolSessionsDao,
        db.patrolEventsDao,
        db.checkpointsDao,
        db.routesDao,
        db.routeCheckpointsDao,
        patrolFindingsDao: db.patrolFindingsDao,
      ),
      _MockPatrolRemoteDataSource(),
      db.outboxDao,
      LocalSequenceGenerator(db.syncStateDao),
      mediaAssetsDao: db.mediaAssetsDao,
      outboxUploadsDao: db.outboxUploadsDao,
      syncStateDao: db.syncStateDao,
      dutyServerConfirmed: (_) async => false,
    );

    await expectLater(
      pendingRepository.startPatrolSession(
        dutySessionId: 'duty-1',
        guardUserId: 'user-1',
        assignmentId: 'assignment-1',
        routeId: 'route-1',
        routeVersion: 1,
        sequenceMode: 'fixed',
      ),
      throwsA(
        predicate((error) => error.toString().contains('DUTY_NOT_SERVER_CONFIRMED')),
      ),
    );

    expect(await db.select(db.patrolSessions).get(), isEmpty);
    expect(await db.select(db.outbox).get(), isEmpty);
  });
}
