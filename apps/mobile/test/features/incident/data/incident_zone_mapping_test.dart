import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/database/app_database.dart' hide Incident, IncidentPriority;
import 'package:secpat_mobile/core/sync/local_sequence_generator.dart';
import 'package:secpat_mobile/features/incident/data/datasources/incident_local_datasource.dart';
import 'package:secpat_mobile/features/incident/data/repositories/incident_repository_impl.dart';
import 'package:secpat_mobile/features/incident/domain/repositories/incident_repository.dart';

void main() {
  late AppDatabase database;
  late IncidentRepositoryImpl repository;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    database = AppDatabase.forTesting();
    repository = IncidentRepositoryImpl(
      IncidentLocalDataSourceImpl(
        database.incidentsDao,
        database.incidentPrioritiesDao,
      ),
      database.outboxDao,
      database.mediaAssetsDao,
      LocalSequenceGenerator(database.syncStateDao),
      outboxUploadsDao: database.outboxUploadsDao,
    );
  });

  tearDown(() => database.close());

  test('payload outbox menyertakan building_id dan zone_id', () async {
    await database.incidentPrioritiesDao.insertPriority(
      IncidentPrioritiesCompanion.insert(
        id: 'p1',
        code: 'normal',
        name: 'Normal',
        sortOrder: 1,
      ),
    );

    final incident = await repository.createIncident(CreateIncidentParams(
      title: 'Lampu mati',
      description: 'Koridor gelap',
      priorityId: 'p1',
      buildingId: 'b1',
      zoneId: 'z1',
      occurredAtDevice: DateTime.utc(2026, 12, 12),
    ));

    final outbox = await database.outboxDao.getPendingOutbox(limit: 5);
    expect(outbox.single.payloadJson, contains('"building_id":"b1"'));
    expect(outbox.single.payloadJson, contains('"zone_id":"z1"'));

    final stored = await database.incidentsDao.getIncident(incident.id);
    expect(stored?.buildingId, 'b1');
    expect(stored?.zoneId, 'z1');
  });
}
