import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matcher/matcher.dart' as matcher;
import 'package:secpat_mobile/core/database/app_database.dart' hide Incident, IncidentPriority;
import 'package:secpat_mobile/core/sync/local_sequence_generator.dart';
import 'package:secpat_mobile/features/incident/data/datasources/incident_local_datasource.dart';
import 'package:secpat_mobile/features/incident/data/repositories/incident_repository_impl.dart';
import 'package:secpat_mobile/features/incident/domain/usecases/acknowledge_incident_usecase.dart';

void main() {
  late AppDatabase database;
  late AcknowledgeIncidentUseCase acknowledgeIncidentUseCase;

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
    );
    acknowledgeIncidentUseCase = AcknowledgeIncidentUseCase(repository);
  });

  tearDown(() async {
    await database.close();
  });

  group('AcknowledgeIncidentUseCase', () {
    test('acknowledges incident locally and enqueues incident.acknowledged', () async {
      // Setup priorities first
      await database.incidentPrioritiesDao.insertPriority(
        IncidentPrioritiesCompanion.insert(
          id: 'priority-urgent',
          code: 'urgent',
          name: 'Urgent',
          color: const Value('#FF0000'),
          sortOrder: 1,
        ),
      );

      // Insert incident locally
      final incident = IncidentsCompanion.insert(
        id: 'incident-1',
        reportNumber: Value('INC-001'),
        title: 'Urgent Incident',
        description: 'Critical issue',
        status: 'submitted',
        priorityId: Value('priority-urgent'),
        reporterUserId: 'user-1',
        occurredAtDevice: Value(DateTime.now().toUtc()),
        reportedAtDevice: Value(DateTime.now().toUtc()),
        receivedAtServer: Value(DateTime.now().toUtc()),
      );
      await database.incidentsDao.insertIncident(incident);

      await acknowledgeIncidentUseCase('incident-1');

      // Verify local incident updated
      final localIncident = await database.incidentsDao.getIncident('incident-1');
      expect(localIncident, matcher.isNotNull);
      expect(localIncident!.status, 'submitted');
      expect(localIncident.acknowledgementState, 'syncing');

      // Verify outbox event enqueued
      final outbox = await database.select(database.outbox).get();
      expect(outbox, hasLength(1));
      expect(outbox.single.eventType, 'incident.acknowledged');
      final payload = outbox.single.payloadJson;
      expect(payload, contains('"incident_id":"incident-1"'));
      expect(payload, isNot(contains('"status":"acknowledged"')));
    });

    test('acknowledgement tidak menimpa receivedAtServer', () async {
      await database.incidentPrioritiesDao.insertPriority(
        IncidentPrioritiesCompanion.insert(
          id: 'priority-urgent',
          code: 'urgent',
          name: 'Urgent',
          color: const Value('#FF0000'),
          sortOrder: 1,
        ),
      );

      final incident = IncidentsCompanion.insert(
        id: 'incident-1',
        reportNumber: Value('INC-001'),
        title: 'Urgent Incident',
        description: 'Critical issue',
        status: 'submitted',
        priorityId: Value('priority-urgent'),
        reporterUserId: 'user-1',
        occurredAtDevice: Value(DateTime.now().toUtc()),
        reportedAtDevice: Value(DateTime.now().toUtc()),
        receivedAtServer: Value(DateTime.now().toUtc()),
      );
      await database.incidentsDao.insertIncident(incident);

      await acknowledgeIncidentUseCase('incident-1');

      final localIncident = await database.incidentsDao.getIncident('incident-1');
      expect(localIncident, matcher.isNotNull);
      expect(localIncident!.status, 'submitted');
      expect(localIncident.acknowledgementState, 'syncing');
      expect(localIncident.receivedAtServer, matcher.isNotNull);
    });

    test('throws when incident not found', () async {
      await expectLater(
        () => acknowledgeIncidentUseCase('non-existent'),
        throwsA(isA<Exception>()),
      );
    });
  });
}