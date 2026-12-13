import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matcher/matcher.dart' as matcher;
import 'package:secpat_mobile/core/database/app_database.dart' hide Incident, IncidentPriority;
import 'package:secpat_mobile/core/sync/local_sequence_generator.dart';
import 'package:secpat_mobile/features/incident/data/datasources/incident_local_datasource.dart';
import 'package:secpat_mobile/features/incident/data/datasources/incident_remote_datasource.dart';
import 'package:secpat_mobile/features/incident/data/models/incident_detail.dart';
import 'package:secpat_mobile/features/incident/data/repositories/incident_repository_impl.dart';
import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';
import 'package:secpat_mobile/features/incident/domain/usecases/pull_urgent_incidents_usecase.dart';

class _FakeIncidentRemoteDataSource implements IncidentRemoteDataSource {
  final List<Incident> _urgentIncidents = [];
  bool _shouldFail = false;

  void setUrgentIncidents(List<Incident> incidents) {
    _urgentIncidents.clear();
    _urgentIncidents.addAll(incidents);
  }

  void setShouldFail(bool shouldFail) {
    _shouldFail = shouldFail;
  }

  @override
  Future<IncidentDetail> getIncidentDetail(String incidentId) =>
      throw UnimplementedError();

  @override
  Future<Incident> createIncident(Incident incident) => throw UnimplementedError();

  @override
  Future<List<IncidentPriority>> getPriorities() => throw UnimplementedError();

  @override
  Future<List<Incident>> getMyIncidents(String userId, {DateTime? from, DateTime? to}) => throw UnimplementedError();

  @override
  Future<List<Incident>> pullUrgentIncidents() async {
    if (_shouldFail) throw Exception('network error');
    return _urgentIncidents;
  }

  @override
  Future<void> acknowledgeIncident(String incidentId) async {
    if (_shouldFail) throw Exception('network error');
  }
}

void main() {
  late AppDatabase database;
  late PullUrgentIncidentsUseCase pullUrgentIncidentsUseCase;
  late _FakeIncidentRemoteDataSource fakeRemoteDataSource;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() async {
    database = AppDatabase.forTesting();
    fakeRemoteDataSource = _FakeIncidentRemoteDataSource();
    final repository = IncidentRepositoryImpl(
      IncidentLocalDataSourceImpl(
        database.incidentsDao,
        database.incidentPrioritiesDao,
      ),
      database.outboxDao,
      database.mediaAssetsDao,
      LocalSequenceGenerator(database.syncStateDao),
    );
    pullUrgentIncidentsUseCase = PullUrgentIncidentsUseCase(
      repository,
      fakeRemoteDataSource,
    );
  });

  tearDown(() async {
    await database.close();
  });

  group('PullUrgentIncidentsUseCase', () {
    test('pulls urgent incidents and upserts them locally', () async {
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

      final urgentIncidents = [
        Incident(
          id: 'incident-1',
          reportNumber: 'INC-001',
          title: 'Urgent Incident 1',
          description: 'Critical issue',
          status: 'submitted',
          priorityId: 'priority-urgent',
          reporterUserId: 'user-1',
          occurredAtDevice: DateTime.now().toUtc(),
          reportedAtDevice: DateTime.now().toUtc(),
          receivedAtServer: DateTime.now().toUtc(),
          idempotencyKey: 'idem-1',
        ),
        Incident(
          id: 'incident-2',
          reportNumber: 'INC-002',
          title: 'Urgent Incident 2',
          description: 'Another critical issue',
          status: 'submitted',
          priorityId: 'priority-urgent',
          reporterUserId: 'user-2',
          occurredAtDevice: DateTime.now().toUtc(),
          reportedAtDevice: DateTime.now().toUtc(),
          receivedAtServer: DateTime.now().toUtc(),
          idempotencyKey: 'idem-2',
        ),
      ];

      fakeRemoteDataSource.setUrgentIncidents(urgentIncidents);

      await pullUrgentIncidentsUseCase();

      // Verify incidents were upserted locally
      final localIncidents = await database.incidentsDao.getIncidentsByReporter('user-1');
      expect(localIncidents.length, 1);
      expect(localIncidents.first.title, 'Urgent Incident 1');
      expect(localIncidents.first.receivedAtServer, matcher.isNotNull);

      final localIncidents2 = await database.incidentsDao.getIncidentsByReporter('user-2');
      expect(localIncidents2.length, 1);
      expect(localIncidents2.first.title, 'Urgent Incident 2');
    });

    test('updates existing urgent incident on pull', () async {
      await database.incidentPrioritiesDao.insertPriority(
        IncidentPrioritiesCompanion.insert(
          id: 'priority-urgent',
          code: 'urgent',
          name: 'Urgent',
          color: const Value('#FF0000'),
          sortOrder: 1,
        ),
      );

      // Insert existing incident
      final existingIncident = IncidentsCompanion.insert(
        id: 'incident-1',
        reportNumber: Value('INC-001'),
        title: 'Old Title',
        description: 'Old description',
        status: 'submitted',
        priorityId: Value('priority-urgent'),
        reporterUserId: 'user-1',
        occurredAtDevice: Value(DateTime.now().toUtc()),
        reportedAtDevice: Value(DateTime.now().toUtc()),
        receivedAtServer: Value(DateTime.now().toUtc().subtract(const Duration(hours: 1))),
      );
      await database.incidentsDao.insertIncident(existingIncident);

      final updatedIncidents = [
        Incident(
          id: 'incident-1',
          reportNumber: 'INC-001',
          title: 'Updated Title',
          description: 'Updated description',
          status: 'acknowledged',
          priorityId: 'priority-urgent',
          reporterUserId: 'user-1',
          occurredAtDevice: DateTime.now().toUtc(),
          reportedAtDevice: DateTime.now().toUtc(),
          receivedAtServer: DateTime.now().toUtc(),
          idempotencyKey: 'idem-1',
        ),
      ];

      fakeRemoteDataSource.setUrgentIncidents(updatedIncidents);

      await pullUrgentIncidentsUseCase();

      // Verify incident was updated
      final localIncident = await database.incidentsDao.getIncident('incident-1');
      expect(localIncident, matcher.isNotNull);
      expect(localIncident!.title, 'Updated Title');
      expect(localIncident.status, 'acknowledged');
    });
  });
}