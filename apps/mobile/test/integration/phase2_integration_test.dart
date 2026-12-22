import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'package:sqlite3/open.dart';

import 'package:secpat_mobile/core/crypto/qr_signature_verifier.dart';
import 'package:secpat_mobile/core/database/app_database.dart'
    hide
        Incident,
        IncidentPriority,
        User,
        DutySession,
        PatrolSession,
        PatrolEvent,
        Checkpoint,
        Route,
        RouteCheckpoint;
import 'package:secpat_mobile/core/security/secure_storage.dart';
import 'package:secpat_mobile/core/sync/local_sequence_generator.dart';
import 'package:secpat_mobile/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:secpat_mobile/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:secpat_mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:secpat_mobile/features/auth/domain/entities/auth_result.dart';
import 'package:secpat_mobile/features/auth/domain/entities/user.dart';
import 'package:secpat_mobile/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:secpat_mobile/features/auth/domain/usecases/get_offline_ticket_usecase.dart';
import 'package:secpat_mobile/features/auth/domain/usecases/login_usecase.dart';
import 'package:secpat_mobile/features/auth/domain/usecases/logout_usecase.dart';
import 'package:secpat_mobile/features/auth/domain/usecases/refresh_token_usecase.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:secpat_mobile/features/duty/data/datasources/duty_local_datasource.dart';
import 'package:secpat_mobile/features/duty/data/datasources/duty_remote_datasource.dart';
import 'package:secpat_mobile/features/duty/data/repositories/duty_repository_impl.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_session.dart';
import 'package:secpat_mobile/features/face_verification/domain/entities/face_verification_params.dart';
import 'package:secpat_mobile/features/face_verification/data/repositories/face_verification_repository_impl.dart';
import 'package:secpat_mobile/features/face_verification/domain/usecases/record_face_verification_usecase.dart';
import 'package:secpat_mobile/features/incident/data/datasources/incident_local_datasource.dart';
import 'package:secpat_mobile/features/incident/data/datasources/incident_remote_datasource.dart';
import 'package:secpat_mobile/features/incident/data/models/incident_detail.dart';
import 'package:secpat_mobile/features/incident/data/repositories/incident_repository_impl.dart';
import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';
import 'package:secpat_mobile/features/incident/domain/repositories/incident_repository.dart';
import 'package:secpat_mobile/features/incident/domain/usecases/acknowledge_incident_usecase.dart';
import 'package:secpat_mobile/features/incident/domain/usecases/create_incident_usecase.dart';
import 'package:secpat_mobile/features/incident/domain/usecases/get_urgent_incidents_usecase.dart';
import 'package:secpat_mobile/features/incident/domain/usecases/pull_urgent_incidents_usecase.dart';
import 'package:secpat_mobile/features/master_sync/data/datasources/master_sync_remote_datasource.dart';
import 'package:secpat_mobile/features/master_sync/data/repositories/master_sync_repository_impl.dart';
import 'package:secpat_mobile/features/master_sync/domain/usecases/sync_master_data_usecase.dart';
import 'package:secpat_mobile/features/patrol/data/datasources/patrol_local_datasource.dart';
import 'package:secpat_mobile/features/patrol/data/datasources/patrol_remote_datasource.dart';
import 'package:secpat_mobile/features/patrol/data/repositories/patrol_repository_impl.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/checkpoint.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_event.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/route.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/route_checkpoint.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/checklist_item.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/scan_result.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/scan_checkpoint_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/take_checkpoint_photo_usecase.dart';
import 'package:secpat_mobile/features/sync/data/datasources/sync_remote_datasource.dart';
import 'package:secpat_mobile/features/sync/data/repositories/media_upload_coordinator.dart';
import 'package:secpat_mobile/features/sync/data/repositories/sync_pull_coordinator.dart';
import 'package:secpat_mobile/features/sync/data/repositories/sync_pull_processor.dart';
import 'package:secpat_mobile/features/sync/data/repositories/sync_repository_impl.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  // Di Android, Drift memakai sqlite3 FFI. Aplikasi produksi mengarahkannya ke
  // libsqlcipher.so lewat openCipherOnAndroid; test device harus melakukan hal
  // yang sama karena plugin sqlcipher tidak menyediakan libsqlite3.so.
  if (Platform.isAndroid) {
    open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
  }

  test('alur penuh online: login, master sync, duty, 3 checkpoint, foto, '
      'selesai, checkout, sync tanpa duplikasi', () async {
    final harness = await _Harness.create();
    addTearDown(harness.close);

    final authState = await harness.login();
    expect(authState.user.id, 'guard-1');
    expect(authState.user.username, 'guard1');

    await harness.syncMaster();
    expect(await harness.db.select(harness.db.checkpoints).get(), hasLength(3));
    final checklistItems =
        await harness.db.checkpointChecklistItemsDao.getForCheckpoint('cp-1');
    expect(checklistItems.map((item) => item.itemKey).toList(), ['kondisi']);
    expect(checklistItems.single.label, 'Kondisi area 1');
    final routeCheckpoints =
        await harness.patrolRepository.getRouteCheckpoints('route-1');
    expect(
      routeCheckpoints.map((checkpoint) => checkpoint.sequenceOrder).toList(),
      [1, 2, 3],
    );
    expect(
      routeCheckpoints.map((checkpoint) => checkpoint.checkpointName).toList(),
      ['Checkpoint 1', 'Checkpoint 2', 'Checkpoint 3'],
    );

    final duty = await harness.dutyRepository.checkIn(
      assignmentId: 'assignment-1',
      guardUserId: 'guard-1',
      deviceId: 'device-1',
      checkInAt: DateTime.now().toUtc(),
    );
    await harness.syncOnce();
    expect(await harness.pendingCount(), 0);

    final patrol = await harness.patrolRepository.startPatrolSession(
      dutySessionId: duty.id,
      guardUserId: 'guard-1',
      assignmentId: 'assignment-1',
      routeId: 'route-1',
      routeVersion: 1,
      sequenceMode: 'fixed',
    );
    await harness.syncOnce();
    expect(await harness.pendingCount(), 0);

    // Tapping "Mulai Patroli" twice must resume the same run instead of
    // leaving a second active session that blocks check-out.
    final resumed = await harness.patrolRepository.startPatrolSession(
      dutySessionId: duty.id,
      guardUserId: 'guard-1',
      assignmentId: 'assignment-1',
      routeId: 'route-1',
      routeVersion: 1,
      sequenceMode: 'fixed',
    );
    expect(resumed.id, patrol.id);

    for (final routeCheckpoint in routeCheckpoints) {
      final scan = await harness.scan(patrol, routeCheckpoint.checkpointId);
      expect(scan, isA<ScanValid>());

      final media = await harness.capturePhoto();
      expect(await File(media.path).exists(), isTrue);
      expect(media.sizeBytes, greaterThan(0));

      await harness.patrolRepository.recordPatrolEvent(
        patrolSessionId: patrol.id,
        checkpointId: routeCheckpoint.checkpointId,
        guardUserId: 'guard-1',
        sequenceNumber: routeCheckpoint.sequenceOrder,
        scannedAt: DateTime.now().toUtc(),
        photoRequired: true,
        photoPath: media.path,
        photoSha256: media.sha256,
        photoFileSize: media.sizeBytes,
        gpsLatitude: -6.2,
        gpsLongitude: 106.8,
        gpsAccuracyM: 4.5,
        qrSignature: 'integration-signature',
      );
    }
    expect(await harness.pendingCount(), 3);

    // Server menerima event tetapi response hilang. Retry harus menghasilkan
    // status duplicate, bukan event kedua di server.
    harness.syncRemote.dropResponseOnce = true;
    await harness.syncOnce();
    // Events are pushed as one batch, so a lost response leaves the whole
    // batch pending for a duplicate-safe retry.
    expect(await harness.pendingCount(), 3);
    await harness.drainSync();
    expect(await harness.pendingCount(), 0);
    final scannedEvents = harness.syncRemote.checkpointEvents
        .where((event) => event['event_type'] == 'patrol.checkpoint_scanned')
        .toList();
    expect(scannedEvents, hasLength(3));
    expect(
      scannedEvents.map((event) => event['event_id']).toSet(),
      hasLength(3),
    );

    await harness.patrolRepository.recordChecklistResults(
      patrolSessionId: patrol.id,
      checkpointId: routeCheckpoints.first.checkpointId,
      results: const [
        ChecklistResult(
          itemKey: 'kondisi',
          label: 'Kondisi area',
          result: 'fail',
          note: 'Lampu mati',
          urgency: 'medium',
        ),
      ],
      checkedAt: DateTime.now().toUtc(),
    );
    await harness.syncOnce();
    expect(await harness.pendingCount(), 0);
    final checklistEvents = harness.syncRemote.checkpointEvents
        .where((event) => event['event_type'] == 'checklist.submitted')
        .toList();
    expect(checklistEvents, hasLength(1));
    final pushedResults =
        (checklistEvents.single['data'] as Map)['results'] as List;
    expect(pushedResults, hasLength(1));
    expect((pushedResults.single as Map)['urgency'], 'medium');
    expect((pushedResults.single as Map)['finding_id'], isNotNull);

    final mediaAssets = await harness.db.select(harness.db.mediaAssets).get();
    expect(mediaAssets, hasLength(3));
    expect(mediaAssets.every((asset) => asset.serverMediaId != null), isTrue);
    for (final asset in mediaAssets) {
      expect(await File(asset.filePath).exists(), isTrue);
    }

    await harness.patrolRepository.completePatrolSession(patrol.id);
    expect(
      await harness.db.patrolSessionsDao
          .getActivePatrolSessionForDuty(duty.id),
      isNull,
    );
    await harness.syncOnce();
    expect(await harness.pendingCount(), 0);
    expect(harness.syncRemote.completedPatrolSessions, hasLength(1));
    expect(
      harness.syncRemote.completedPatrolSessions.single,
      startsWith('server-patrol-'),
    );

    await harness.dutyRepository.checkOut(
      dutySessionId: duty.id,
      checkOutAt: DateTime.now().toUtc(),
    );
    await harness.syncOnce();
    expect(await harness.pendingCount(), 0);
    expect(harness.syncRemote.endedDutySessions, hasLength(1));

    await harness.syncOnce();
    expect(
      harness.syncRemote.checkpointEvents
          .where((event) => event['event_type'] == 'patrol.checkpoint_scanned'),
      hasLength(3),
    );
    expect(harness.syncRemote.dutyStartCount, 1);
    expect(harness.syncRemote.patrolStartCount, 1);
    expect(harness.syncRemote.dutyEndCount, 1);
    expect(harness.syncRemote.patrolCompleteCount, 1);
  });

  test('alur offline: outbox tertahan saat offline lalu tersinkron tanpa '
      'duplikasi', () async {
    final harness = await _Harness.create();
    addTearDown(harness.close);

    await harness.login();
    await harness.syncMaster();

    final duty = await harness.dutyRepository.checkIn(
      assignmentId: 'assignment-1',
      guardUserId: 'guard-1',
      deviceId: 'device-1',
      checkInAt: DateTime.now().toUtc(),
    );
    final patrol = await harness.patrolRepository.startPatrolSession(
      dutySessionId: duty.id,
      guardUserId: 'guard-1',
      assignmentId: 'assignment-1',
      routeId: 'route-1',
      routeVersion: 1,
      sequenceMode: 'fixed',
    );

    final routeCheckpoints =
        await harness.patrolRepository.getRouteCheckpoints('route-1');
    for (final routeCheckpoint in routeCheckpoints) {
      expect(
        await harness.scan(patrol, routeCheckpoint.checkpointId),
        isA<ScanValid>(),
      );
      final media = await harness.capturePhoto();
      await harness.patrolRepository.recordPatrolEvent(
        patrolSessionId: patrol.id,
        checkpointId: routeCheckpoint.checkpointId,
        guardUserId: 'guard-1',
        sequenceNumber: routeCheckpoint.sequenceOrder,
        scannedAt: DateTime.now().toUtc(),
        photoRequired: true,
        photoPath: media.path,
        photoSha256: media.sha256,
        photoFileSize: media.sizeBytes,
        gpsLatitude: -6.2,
        gpsLongitude: 106.8,
        gpsAccuracyM: 4.5,
      );
    }
    await harness.patrolRepository.completePatrolSession(patrol.id);
    await harness.dutyRepository.checkOut(
      dutySessionId: duty.id,
      checkOutAt: DateTime.now().toUtc(),
    );

    harness.syncRemote.online = false;
    await harness.syncOnce();
    expect(await harness.pendingCount(), greaterThan(0));
    expect(harness.syncRemote.checkpointEvents, isEmpty);
    expect(harness.syncRemote.dutyStartCount, 0);

    // Jaringan kembali: anggap backoff sudah lewat, lalu background sync
    // menjalankan ulang outbox.
    harness.syncRemote.online = true;
    await harness.drainSync(maxAttempts: 8);

    expect(await harness.pendingCount(), 0);
    expect(harness.syncRemote.checkpointEvents, hasLength(3));
    expect(harness.syncRemote.dutyStartCount, 1);
    expect(harness.syncRemote.patrolStartCount, 1);
    expect(harness.syncRemote.patrolCompleteCount, 1);
    expect(harness.syncRemote.dutyEndCount, 1);

    final eventIds = harness.syncRemote.checkpointEvents
        .map((event) => event['event_id'])
        .toList();
    expect(eventIds.toSet(), hasLength(eventIds.length));

    await harness.drainSync();
    expect(harness.syncRemote.checkpointEvents, hasLength(3));
  });

  test('insiden urgent: buat, pull inbox, acknowledge, dan sync ke remote',
      () async {
    final harness = await _Harness.create();
    addTearDown(harness.close);

    await harness.login();
    await harness.syncMaster();

    final created = await CreateIncidentUseCase(harness.incidentRepository)(
      CreateIncidentParams(
        title: 'Lampu koridor mati',
        description: 'Koridor lantai 2 gelap sejak pagi',
        priorityId: 'priority-urgent',
        reporterUserId: 'guard-1',
        occurredAtDevice: DateTime.now().toUtc(),
      ),
    );
    expect(created.status, 'submitted');

    harness.incidentRemote.urgentIncidents = [
      created.copyWith(status: 'submitted'),
    ];
    await PullUrgentIncidentsUseCase(
      harness.incidentRepository,
      harness.incidentRemote,
    )();

    final inbox =
        await GetUrgentIncidentsUseCase(harness.incidentRepository)();
    expect(inbox.map((incident) => incident.id), contains(created.id));

    await AcknowledgeIncidentUseCase(
      harness.incidentRepository,
    )(created.id);

    final myIncidents =
        await harness.incidentRepository.getMyIncidents('guard-1');
    expect(myIncidents.single.status, 'submitted');
    expect(myIncidents.single.acknowledgementState, 'syncing');

    final outbox = await harness.db.select(harness.db.outbox).get();
    expect(
      outbox.map((event) => event.eventType),
      contains('incident.acknowledged'),
    );
  });

  test('insiden dengan foto: media terunggah lalu create dikirim dengan media_ids',
      () async {
    final harness = await _Harness.create();
    addTearDown(harness.close);

    await harness.login();
    await harness.syncMaster();

    final media = await harness.capturePhoto();

    final created = await CreateIncidentUseCase(harness.incidentRepository)(
      CreateIncidentParams(
        title: 'Insiden dengan foto',
        description: 'Bukti foto terlampir',
        priorityId: 'priority-urgent',
        reporterUserId: 'guard-1',
        occurredAtDevice: DateTime.now().toUtc(),
        photos: [
          IncidentPhotoParams(
            filePath: media.path,
            sha256: media.sha256,
            fileSize: media.sizeBytes,
          ),
        ],
      ),
    );

    expect(await harness.pendingCount(), 1);

    await harness.drainSync();
    expect(await harness.pendingCount(), 0);

    expect(harness.syncRemote.incidentCreateCalls, 1);

    final mediaAssets = await harness.db.select(harness.db.mediaAssets).get();
    expect(mediaAssets, hasLength(1));
    expect(harness.syncRemote.incidentMediaIds, contains(mediaAssets.single.id));
    expect(mediaAssets.single.serverMediaId, isNotNull);

    final outboxEntry = await harness.db.outboxDao
        .getOutboxEntryByIdempotencyKey(created.idempotencyKey);
    expect(outboxEntry?.eventType, 'incident.created');
    expect(outboxEntry?.status, 'synced');

    final rawIdMap =
        await harness.db.syncStateDao.getSyncState('incident_id_map');
    expect(rawIdMap, contains(created.id));
  });

  test('insiden dengan foto gagal terminal: create ditahan, tetap pending',
      () async {
    final harness = await _Harness.create();
    addTearDown(harness.close);

    await harness.login();
    await harness.syncMaster();

    final media = await harness.capturePhoto();

    final created = await CreateIncidentUseCase(harness.incidentRepository)(
      CreateIncidentParams(
        title: 'Insiden foto gagal',
        description: 'Upload media ditolak server',
        priorityId: 'priority-urgent',
        reporterUserId: 'guard-1',
        occurredAtDevice: DateTime.now().toUtc(),
        photos: [
          IncidentPhotoParams(
            filePath: media.path,
            sha256: media.sha256,
            fileSize: media.sizeBytes,
          ),
        ],
      ),
    );

    harness.syncRemote.mediaFail4xx = true;
    await harness.syncOnce();

    expect(harness.syncRemote.incidentCreateCalls, 0);
    expect(await harness.pendingCount(), 1);

    final outboxEntry = await harness.db.outboxDao
        .getOutboxEntryByIdempotencyKey(created.idempotencyKey);
    expect(outboxEntry?.status, 'pending');
    expect(outboxEntry?.lastError, contains('INCIDENT_MEDIA_PENDING'));

    final uploads = await harness.db.outboxUploadsDao.getPendingUploads();
    expect(uploads, hasLength(0));
    final failedUploads =
        await harness.db.select(harness.db.outboxUploads).get();
    expect(failedUploads.single.status, 'failed');
  });

  test('face verification offline-first: record -> antre -> sync -> POST, '
      'tanpa duplikat', () async {
    final harness = await _Harness.create();
    addTearDown(harness.close);

    // Offline: record hanya mengantre di outbox, tak ada POST.
    harness.syncRemote.online = false;
    final outboxId = await harness.recordFaceVerificationUseCase(
      FaceVerificationParams(
        purpose: 'manual',
        result: 'unavailable',
        performedAtDevice: DateTime.now().toUtc(),
      ),
    );

    expect(harness.syncRemote.faceRecordCalls, 0);
    expect(await harness.pendingCount(), 1);
    final pending = await harness.db.outboxDao.getOutboxEntry(outboxId);
    expect(pending?.eventType, 'face.verification_recorded');
    expect(pending?.status, 'pending');

    // Online + drain: tepat 1 POST, outbox synced.
    harness.syncRemote.online = true;
    await harness.drainSync();

    expect(harness.syncRemote.faceRecordCalls, 1);
    final payload = harness.syncRemote.faceRecordPayloads.single;
    expect(payload['result'], 'unavailable');
    expect(payload['purpose'], 'manual');
    expect(payload.containsKey('similarity_score'), isFalse);
    expect(await harness.pendingCount(), 0);
    final synced = await harness.db.outboxDao.getOutboxEntry(outboxId);
    expect(synced?.status, 'synced');

    // Re-sync: tak ada POST ulang (tanpa duplikat face_verifications).
    await harness.syncRepository.syncAll();
    expect(harness.syncRemote.faceRecordCalls, 1);
  });

  test('face verification 4xx final: outbox rejected, tak retry', () async {
    final harness = await _Harness.create();
    addTearDown(harness.close);

    final outboxId = await harness.recordFaceVerificationUseCase(
      FaceVerificationParams(
        purpose: 'manual',
        result: 'unavailable',
        performedAtDevice: DateTime.now().toUtc(),
      ),
    );

    harness.syncRemote.faceFail4xx = true;
    await harness.syncOnce();

    expect(harness.syncRemote.faceRecordCalls, 0);
    final entry = await harness.db.outboxDao.getOutboxEntry(outboxId);
    expect(entry?.status, 'rejected');
    expect(entry?.lastError, contains('FACE_VERIFY: HTTP_422'));
  });
}

class _Harness {
  final AppDatabase db;
  final _MemorySecureStorage storage;
  final _FakeAuthRemote authRemote;
  final _FakeMasterSyncRemote masterRemote;
  final _FakeSyncRemote syncRemote;
  final _FakeIncidentRemote incidentRemote;
  final _FakeDutyRemote dutyRemote;
  final _FakePatrolRemote patrolRemote;
  final SimpleKeyPair keyPair;
  final String publicKeyBase64;
  final Directory mediaDirectory;

  late final AuthRepositoryImpl authRepository;
  late final DutyRepositoryImpl dutyRepository;
  late final PatrolRepositoryImpl patrolRepository;
  late final IncidentRepositoryImpl incidentRepository;
  late final SyncRepositoryImpl syncRepository;
  late final SyncMasterDataUseCase syncMasterData;
  late final RecordFaceVerificationUseCase recordFaceVerificationUseCase;

  _Harness._({
    required this.db,
    required this.storage,
    required this.authRemote,
    required this.masterRemote,
    required this.syncRemote,
    required this.incidentRemote,
    required this.dutyRemote,
    required this.patrolRemote,
    required this.keyPair,
    required this.publicKeyBase64,
    required this.mediaDirectory,
  }) {
    final sequenceGenerator = LocalSequenceGenerator(db.syncStateDao);
    final patrolLocalDataSource = PatrolLocalDataSourceImpl(
      db.patrolSessionsDao,
      db.patrolEventsDao,
      db.checkpointsDao,
      db.routesDao,
      db.routeCheckpointsDao,
      patrolFindingsDao: db.patrolFindingsDao,
    );

    authRepository = AuthRepositoryImpl(
      AuthLocalDataSourceImpl(storage),
      authRemote,
    );
    dutyRepository = DutyRepositoryImpl(
      DutyLocalDataSourceImpl(db.dutySessionsDao, db.schedulesDao),
      dutyRemote,
      db.outboxDao,
      sequenceGenerator,
      patrolLocalDataSource,
    );
    patrolRepository = PatrolRepositoryImpl(
      patrolLocalDataSource,
      patrolRemote,
      db.outboxDao,
      sequenceGenerator,
      mediaAssetsDao: db.mediaAssetsDao,
      outboxUploadsDao: db.outboxUploadsDao,
      syncStateDao: db.syncStateDao,
    );
    incidentRepository = IncidentRepositoryImpl(
      IncidentLocalDataSourceImpl(
        db.incidentsDao,
        db.incidentPrioritiesDao,
      ),
      db.outboxDao,
      db.mediaAssetsDao,
      sequenceGenerator,
      outboxUploadsDao: db.outboxUploadsDao,
    );
    syncRepository = SyncRepositoryImpl(
      outboxDao: db.outboxDao,
      syncStateDao: db.syncStateDao,
      remoteDataSource: syncRemote,
      deviceIdProvider: () async => 'device-1',
      pullCoordinator: SyncPullCoordinator(
        remoteDataSource: syncRemote,
        syncStateDao: db.syncStateDao,
        processor: SyncPullProcessor(db),
      ),
      mediaUploadCoordinator: MediaUploadCoordinator(
        db: db,
        remoteDataSource: syncRemote,
      ),
      incidentsDao: db.incidentsDao,
      patrolFindingsDao: db.patrolFindingsDao,
    );
    syncMasterData = SyncMasterDataUseCase(
      MasterSyncRepositoryImpl(
        masterRemote,
        db,
        SyncPullProcessor(db),
      ),
    );
    recordFaceVerificationUseCase = RecordFaceVerificationUseCase(
      FaceVerificationRepositoryImpl(db.outboxDao, sequenceGenerator),
    );
  }

  static Future<_Harness> create() async {
    final keyPair = await Ed25519().newKeyPair();
    final publicKey = await keyPair.extractPublicKey();
    final publicKeyBase64 = base64Encode(publicKey.bytes);
    final mediaDirectory =
        await Directory.systemTemp.createTemp('secpat_integration_');

    final syncRemote = _FakeSyncRemote();
    final harness = _Harness._(
      db: AppDatabase.forTesting(),
      storage: _MemorySecureStorage(),
      authRemote: _FakeAuthRemote(),
      masterRemote: _FakeMasterSyncRemote(
        bootstrap: _bootstrapFixture(publicKeyBase64),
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
      ),
      syncRemote: syncRemote,
      incidentRemote: _FakeIncidentRemote(),
      dutyRemote: _FakeDutyRemote(),
      patrolRemote: _FakePatrolRemote(),
      keyPair: keyPair,
      publicKeyBase64: publicKeyBase64,
      mediaDirectory: mediaDirectory,
    );
    return harness;
  }

  Future<Authenticated> login() async {
    final bloc = AuthBloc(
      loginUseCase: LoginUseCase(authRepository),
      logoutUseCase: LogoutUseCase(authRepository),
      getOfflineTicketUseCase: GetOfflineTicketUseCase(authRepository),
      getCurrentUserUseCase: GetCurrentUserUseCase(authRepository),
      refreshTokenUseCase: RefreshTokenUseCase(authRepository),
    );
    addTearDown(bloc.close);
    final stateFuture = bloc.stream.firstWhere(
      (state) => state is Authenticated || state is AuthError,
    );
    bloc.add(const LoginRequested(username: 'guard1', password: 'secret'));
    final state = await stateFuture.timeout(const Duration(seconds: 10));
    expect(state, isA<Authenticated>());
    return state as Authenticated;
  }

  Future<void> syncMaster() => syncMasterData();

  Future<void> syncOnce() async {
    await syncRepository.syncAll();
  }

  Future<void> drainSync({int maxAttempts = 6}) async {
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      await syncOnce();
      if (await pendingCount() == 0) return;
      // Simulasikan backoff retry yang sudah lewat.
      await db.syncStateDao.deleteSyncState('retry_schedule');
    }
    fail('Outbox masih tersisa setelah $maxAttempts percobaan sync');
  }

  Future<int> pendingCount() => db.outboxDao.getPendingCount();

  Future<CapturedMedia> capturePhoto() {
    return TakeCheckpointPhotoUseCase(
      mediaDirectory: () async => mediaDirectory,
    )(
      bytes: _jpegBytes(),
      latitude: -6.2,
      longitude: 106.8,
      accuracy: 4.5,
      capturedAt: DateTime.now().toUtc(),
    );
  }

  Future<ScanResult> scan(PatrolSession session, String checkpointId) async {
    return ScanCheckpointUseCase(patrolRepository)(
      session: session,
      qrPayload: await _buildQrPayload(checkpointId),
    );
  }

  Future<String> _buildQrPayload(String checkpointId) async {
    final issuedAt = DateTime.now().toUtc().toIso8601String();
    final signingMap = <String, dynamic>{
      'checkpoint_id': checkpointId,
      'version': 1,
      'issued_at': issuedAt,
      'public_key_id': '1',
    };
    final signingString = QrSignatureVerifier.canonicalize(signingMap);
    final signature = await Ed25519().sign(
      utf8.encode(signingString),
      keyPair: keyPair,
    );
    return jsonEncode({
      ...signingMap,
      'signature': base64Encode(signature.bytes),
    });
  }

  Future<void> close() async {
    await db.close();
    if (await mediaDirectory.exists()) {
      await mediaDirectory.delete(recursive: true);
    }
  }
}

Uint8List _jpegBytes() {
  final image = img.Image(width: 32, height: 32);
  img.fill(image, color: img.ColorRgb8(255, 0, 0));
  return Uint8List.fromList(img.encodeJpg(image));
}

Map<String, dynamic> _bootstrapFixture(String publicKeyBase64) {
  return {
    'server_time': '2026-12-08T08:00:00Z',
    'offline_lease_hours': 24,
    'user': {
      'id': 'guard-1',
      'name': 'Guard Satu',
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
      for (var index = 1; index <= 3; index++)
        {
          'id': 'cp-$index',
          'zone_id': 'zone-1',
          'code': 'CP-$index',
          'name': 'Checkpoint $index',
          'requires_photo': true,
          'latitude': -6.2,
          'longitude': 106.8,
          'gps_radius_m': 25,
          'is_active': true,
          'qr_public_key': publicKeyBase64,
          'qr_key_version': 1,
          'qr_validity_days': 3650,
          'qr_grace_days': 0,
          'checklist_items': [
            {
              'id': 'cli-$index',
              'checkpoint_id': 'cp-$index',
              'item_key': 'kondisi',
              'label': 'Kondisi area $index',
              'description': 'Periksa area.',
              'is_required': true,
              'sort_order': 1,
              'is_active': true,
            },
          ],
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
        'selfie_min': 0,
        'selfie_max': 0,
        'version': 1,
        'created_by_user_id': 'supervisor-1',
        'checkpoints': [
          for (var index = 1; index <= 3; index++)
            {
              'id': 'rc-$index',
              'route_id': 'route-1',
              'checkpoint_id': 'cp-$index',
              'sequence_order': index,
              'is_required': true,
              'photo_required': true,
            },
        ],
      },
    ],
    'qr_keys': const [],
    'initial_change_cursor': 7,
  };
}

class _MemorySecureStorage implements SecureStorage {
  final Map<String, String> _values = {};

  @override
  Future<void> clearAuth() async {
    _values.remove('auth_token');
    _values.remove('auth_expiry');
    _values.remove('offline_ticket');
    _values.remove('offline_ticket_expiry');
  }

  @override
  Future<void> clearOfflineTicket() async {
    _values.remove('offline_ticket');
    _values.remove('offline_ticket_expiry');
  }

  @override
  Future<String?> getAuthToken() async => _values['auth_token'];

  @override
  Future<String?> getCachedUserJson() async => _values['cached_user'];

  @override
  Future<String?> getCsrfToken() async => _values['csrf_token'];

  @override
  Future<String?> getEncryptionKey() async => _values['encryption_key'];

  @override
  Future<String> getOrCreateDeviceUuid() async => 'device-test';

  @override
  Future<String?> getOfflineTicket() async => _values['offline_ticket'];

  @override
  Future<DateTime?> getOfflineTicketExpiry() async {
    final raw = _values['offline_ticket_expiry'];
    return raw == null ? null : DateTime.tryParse(raw);
  }

  @override
  Future<String?> getServerDeviceId() async => _values['server_device_id'];

  @override
  Future<void> setAuthToken(String token, DateTime expiry) async {
    _values['auth_token'] = token;
    _values['auth_expiry'] = expiry.toIso8601String();
  }

  @override
  Future<void> setCachedUserJson(String json) async {
    _values['cached_user'] = json;
  }

  @override
  Future<void> setCsrfToken(String token) async {
    _values['csrf_token'] = token;
  }

  @override
  Future<void> setEncryptionKey(String key) async {
    _values['encryption_key'] = key;
  }

  @override
  Future<void> setOfflineTicket(String ticket, DateTime expiry) async {
    _values['offline_ticket'] = ticket;
    _values['offline_ticket_expiry'] = expiry.toIso8601String();
  }

  @override
  Future<void> setServerDeviceId(String id) async {
    _values['server_device_id'] = id;
  }
}

class _FakeAuthRemote implements AuthRemoteDataSource {
  static const _user = User(
    id: 'guard-1',
    name: 'Guard Satu',
    username: 'guard1',
    role: 'guard',
    status: 'active',
  );

  @override
  Future<AuthResult> login(String username, String password) async {
    return AuthenticatedResult(
      _user,
      'token-1',
      DateTime.now().add(const Duration(days: 30)),
    );
  }

  @override
  Future<bool> logout() async => true;

  @override
  Future<User?> me() async => _user;
}

class _FakeMasterSyncRemote implements MasterSyncRemoteDataSource {
  final Map<String, dynamic> bootstrap;
  final List<IncidentPriority> priorities;

  _FakeMasterSyncRemote({
    required this.bootstrap,
    required this.priorities,
  });

  @override
  Future<Map<String, dynamic>> fetchBootstrap() async => bootstrap;

  @override
  Future<List<IncidentPriority>> fetchPriorities() async => priorities;
}

class _FakeDutyRemote implements DutyRemoteDataSource {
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
  Future<DutySession> syncDutySession(DutySession session) async => session;
}

class _FakePatrolRemote implements PatrolRemoteDataSource {
  @override
  Future<PatrolSession> startPatrolSession({
    required String dutySessionId,
    required String guardUserId,
    required String assignmentId,
    required String routeId,
    required int routeVersion,
    required String sequenceMode,
    required DateTime startedAt,
  }) =>
      throw UnimplementedError();

  @override
  Future<PatrolSession> completePatrolSession({
    required String patrolSessionId,
    required DateTime completedAt,
  }) =>
      throw UnimplementedError();

  @override
  Future<PatrolEvent> recordPatrolEvent({
    required String patrolSessionId,
    required String checkpointId,
    required String guardUserId,
    required int sequenceNumber,
    required DateTime scannedAt,
    required bool photoRequired,
    String? photoMediaAssetId,
    String? qrSignature,
    String? qrPublicKeyUsed,
    double? gpsLatitude,
    double? gpsLongitude,
    double? gpsAccuracyM,
  }) =>
      throw UnimplementedError();

  @override
  Future<List<Checkpoint>> getCheckpointsByRoute(String routeId) =>
      throw UnimplementedError();

  @override
  Future<Route?> getRoute(String id) => throw UnimplementedError();

  @override
  Future<List<RouteCheckpoint>> getRouteCheckpoints(String routeId) =>
      throw UnimplementedError();

  @override
  Future<bool> validateQrSignature({
    required String checkpointId,
    required String payload,
    required String signature,
    required String publicKey,
  }) =>
      throw UnimplementedError();
}

class _FakeIncidentRemote implements IncidentRemoteDataSource {
  List<Incident> urgentIncidents = const [];
  final List<String> acknowledgedIds = [];

  @override
  Future<void> acknowledgeIncident(String incidentId) async {
    acknowledgedIds.add(incidentId);
  }

  @override
  Future<IncidentDetail> getIncidentDetail(String incidentId) async =>
      throw UnimplementedError();

  @override
  Future<Incident> createIncident(Incident incident) async => incident;

  @override
  Future<List<Incident>> getMyIncidents(String userId, {DateTime? from, DateTime? to}) async => const [];

  @override
  Future<List<IncidentPriority>> getPriorities() async => const [];

  @override
  Future<List<Incident>> pullUrgentIncidents() async => urgentIncidents;
}

class _FakeSyncRemote implements SyncRemoteDataSource {
  bool online = true;
  bool dropResponseOnce = false;

  int dutyStartCount = 0;
  int patrolStartCount = 0;
  int dutyEndCount = 0;
  int patrolCompleteCount = 0;

  final Set<String> acceptedEventIds = {};
  final List<Map<String, dynamic>> checkpointEvents = [];
  final List<String> completedPatrolSessions = [];
  final List<String> endedDutySessions = [];
  int incidentCreateCalls = 0;
  final Set<String> incidentMediaIds = {};
  final Set<String> acknowledgedIncidents = {};
  bool mediaFail4xx = false;
  int _sequence = 0;

  int faceRecordCalls = 0;
  final List<Map<String, dynamic>> faceRecordPayloads = [];
  bool faceFail4xx = false;

  void _ensureOnline() {
    if (!online) throw Exception('offline');
  }

  @override
  Future<String> startDutySession({
    required String assignmentId,
    DateTime? checkInDeviceAt,
  }) async {
    _ensureOnline();
    dutyStartCount++;
    return 'server-duty-${++_sequence}';
  }

  @override
  Future<void> endDutySession({
    required String dutySessionId,
    DateTime? checkOutDeviceAt,
  }) async {
    _ensureOnline();
    dutyEndCount++;
    endedDutySessions.add(dutySessionId);
  }

  @override
  Future<String> startPatrolSession({
    required String dutySessionId,
    String? routeId,
    List<String>? selfieChallenges,
    DateTime? startedAtDevice,
  }) async {
    _ensureOnline();
    patrolStartCount++;
    return 'server-patrol-${++_sequence}';
  }

  @override
  Future<void> completePatrolSession({
    required String patrolSessionId,
    DateTime? completedAtDevice,
  }) async {
    _ensureOnline();
    patrolCompleteCount++;
    completedPatrolSessions.add(patrolSessionId);
  }

  @override
  Future<SyncPushResponse> pushEvents(
    List<Map<String, dynamic>> events, {
    required String syncBatchId,
    required String deviceId,
  }) async {
    _ensureOnline();
    final results = <Map<String, dynamic>>[];
    for (final event in events) {
      final eventId = event['event_id'].toString();
      final duplicate = acceptedEventIds.contains(eventId);
      if (!duplicate) {
        acceptedEventIds.add(eventId);
        checkpointEvents.add(event);
      }
      results.add({
        'event_id': eventId,
        'status': duplicate ? 'duplicate' : 'accepted',
        'server_event_id': eventId,
        'retryable': false,
      });
    }

    if (dropResponseOnce) {
      dropResponseOnce = false;
      throw Exception('response lost after server accepted events');
    }

    return SyncPushResponse(results: results);
  }

  @override
  Future<SyncPullResponse> pull({required int cursor, int limit = 200}) async {
    _ensureOnline();
    return SyncPullResponse(nextCursor: cursor);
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
    _ensureOnline();
    if (mediaFail4xx) {
      throw DioException(
        requestOptions: RequestOptions(path: '/api/v1/media/upload-sessions'),
        response: Response(
          statusCode: 422,
          data: {'code': 'INVALID_MEDIA'},
          requestOptions: RequestOptions(path: '/api/v1/media/upload-sessions'),
        ),
      );
    }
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
    _ensureOnline();
  }

  @override
  Future<MediaCompleteResult> completeMediaUpload({required String mediaId}) async {
    _ensureOnline();
    return MediaCompleteResult(
      mediaId: mediaId,
      serverMediaId: 'server-$mediaId',
      status: 'uploaded',
    );
  }

  @override
  Future<String> createIncident(
    Map<String, dynamic> payload,
    List<String> mediaIds,
  ) async {
    _ensureOnline();
    incidentCreateCalls++;
    incidentMediaIds.addAll(mediaIds);
    return 'server-incident-${++_sequence}';
  }

  @override
  Future<Map<String, dynamic>> createPatrolFinding({
    required String patrolSessionId,
    required Map<String, dynamic> payload,
  }) async {
    _ensureOnline();
    return {'id': 'server-finding-${++_sequence}'};
  }

  @override
  Future<void> acknowledgeIncident(String serverIncidentId, {String? note}) async {
    _ensureOnline();
    acknowledgedIncidents.add(serverIncidentId);
  }

  @override
  Future<void> recordFaceVerification(Map<String, dynamic> payload) async {
    _ensureOnline();
    if (faceFail4xx) {
      throw DioException(
        requestOptions:
            RequestOptions(path: '/api/v1/face-verifications'),
        response: Response(
          statusCode: 422,
          data: {'code': 'INVALID_FACE_VERIFICATION'},
          requestOptions: RequestOptions(path: '/api/v1/face-verifications'),
        ),
      );
    }
    faceRecordCalls++;
    faceRecordPayloads.add(payload);
  }

  @override
  Future<BootstrapResponse> bootstrap() async {
    _ensureOnline();
    return const BootstrapResponse(cursor: 0, syncToken: 'token');
  }
}
