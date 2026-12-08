import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matcher/matcher.dart' as matcher;
import 'package:secpat_mobile/core/database/app_database.dart' hide Incident, IncidentPriority;
import 'package:secpat_mobile/core/sync/local_sequence_generator.dart';
import 'package:secpat_mobile/features/incident/data/datasources/incident_local_datasource.dart';
import 'package:secpat_mobile/features/incident/data/repositories/incident_repository_impl.dart';
import 'package:secpat_mobile/features/incident/domain/repositories/incident_repository.dart';
import 'package:secpat_mobile/features/incident/domain/usecases/create_incident_usecase.dart';

void main() {
  late AppDatabase database;
  late CreateIncidentUseCase createIncidentUseCase;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() async {
    database = AppDatabase.forTesting();
    final repository = IncidentRepositoryImpl(
      IncidentLocalDataSourceImpl(
        database.incidentsDao,
        database.incidentPrioritiesDao,
      ),
      database.outboxDao,
      database.mediaAssetsDao,
      LocalSequenceGenerator(database.syncStateDao),
      outboxUploadsDao: database.outboxUploadsDao,
    );
    createIncidentUseCase = CreateIncidentUseCase(repository);
  });

  tearDown(() async {
    await database.close();
  });

  group('CreateIncidentUseCase', () {
    test('creates incident locally with status=submitted, enqueues incident.created', () async {
      // Insert priority first (normal priority)
      await database.incidentPrioritiesDao.insertPriority(
        IncidentPrioritiesCompanion.insert(
          id: 'priority-normal',
          code: 'normal',
          name: 'Normal',
          color: const Value('#0000FF'),
          sortOrder: 2,
        ),
      );

      final params = CreateIncidentParams(
        title: 'Test Incident',
        description: 'Description here',
        priorityId: 'priority-normal',
        dutySessionId: 'duty-1',
        patrolSessionId: 'patrol-1',
        checkpointId: 'cp-1',
        latitude: -6.2,
        longitude: 106.8,
        gpsAccuracyM: 10.0,
        occurredAtDevice: DateTime.now().toUtc(),
        photos: [],
      );

      final incident = await createIncidentUseCase(params);

      expect(incident.title, 'Test Incident');
      expect(incident.status, 'submitted');
      expect(incident.receivedAtServer, matcher.isNull);

      // Verify outbox enqueued
      final outbox = await database.select(database.outbox).get();
      expect(outbox, hasLength(1));
      expect(outbox.single.eventType, 'incident.created');
      expect(outbox.single.payloadJson, contains('"title":"Test Incident"'));
      expect(outbox.single.idempotencyKey, incident.idempotencyKey);
    });

    test('urgent priority: hanya incident.created, sebaran urgent urusan server', () async {
      await database.incidentPrioritiesDao.insertPriority(
        IncidentPrioritiesCompanion.insert(
          id: 'priority-urgent',
          code: 'urgent',
          name: 'Urgent',
          color: const Value('#FF0000'),
          sortOrder: 1,
        ),
      );

      final params = CreateIncidentParams(
        title: 'Urgent Incident',
        description: 'Critical',
        priorityId: 'priority-urgent',
        occurredAtDevice: DateTime.now().toUtc(),
        photos: [],
      );

      await createIncidentUseCase(params);

      // Tidak ada incident.urgent_broadcast lagi; hanya incident.created.
      final outbox = await database.select(database.outbox).get();
      expect(outbox.length, 1);
      expect(outbox.single.eventType, 'incident.created');
    });

    test('foto insiden: enqueue outbox_upload per aset, terikat outbox incident.created', () async {
      final params = CreateIncidentParams(
        title: 'Insiden Berfoto',
        description: 'Dengan lampiran',
        priorityId: 'priority-normal',
        occurredAtDevice: DateTime.now().toUtc(),
        photos: [
          IncidentPhotoParams(
            filePath: '/tmp/a.jpg',
            sha256: 'aa',
            fileSize: 10,
          ),
          IncidentPhotoParams(
            filePath: '/tmp/b.jpg',
            sha256: 'bb',
            fileSize: 20,
          ),
        ],
      );

      await createIncidentUseCase(params);

      final outbox = await database.select(database.outbox).get();
      expect(outbox, hasLength(1));
      expect(outbox.single.eventType, 'incident.created');

      final uploads = await database.outboxUploadsDao.getPendingUploads(limit: 10);
      expect(uploads, hasLength(2));
      for (final upload in uploads) {
        expect(upload.outboxId, outbox.single.id);
        expect(upload.status, 'pending');
      }

      final assets = await database.select(database.mediaAssets).get();
      expect(assets, hasLength(2));
    });

    test('offline: incident saved, synced when online', () async {
      await database.incidentPrioritiesDao.insertPriority(
        IncidentPrioritiesCompanion.insert(
          id: 'priority-normal',
          code: 'normal',
          name: 'Normal',
          color: const Value('#0000FF'),
          sortOrder: 2,
        ),
      );

      final params = CreateIncidentParams(
        title: 'Offline Incident',
        description: 'No network',
        priorityId: 'priority-normal',
        occurredAtDevice: DateTime.now().toUtc(),
        photos: [],
      );

      final incident = await createIncidentUseCase(params);

      expect(incident.id, isNotEmpty);
      expect(incident.status, 'submitted');
      expect(incident.receivedAtServer, matcher.isNull);

      // Outbox should have pending event
      final outbox = await database.select(database.outbox).get();
      expect(outbox.single.status, 'pending');
    });

    test('memakai reporterUserId dari params saat diberikan', () async {
      final params = CreateIncidentParams(
        title: 'Laporan Guard',
        description: 'Dari user yang login',
        priorityId: 'priority-normal',
        reporterUserId: 'guard-9',
        occurredAtDevice: DateTime.now().toUtc(),
      );

      final incident = await createIncidentUseCase(params);

      expect(incident.reporterUserId, 'guard-9');
      final rows = await database.select(database.incidents).get();
      expect(rows.single.reporterUserId, 'guard-9');
    });
  });
}