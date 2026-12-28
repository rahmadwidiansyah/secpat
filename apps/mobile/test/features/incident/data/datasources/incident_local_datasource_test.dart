import 'package:flutter_test/flutter_test.dart';

import 'package:secpat_mobile/core/database/app_database.dart' hide Incident;
import 'package:secpat_mobile/features/incident/data/datasources/incident_local_datasource.dart';
import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';

void main() {
  late AppDatabase db;
  late IncidentLocalDataSourceImpl local;

  setUp(() {
    db = AppDatabase.forTesting();
    local = IncidentLocalDataSourceImpl(
      db.incidentsDao,
      db.incidentPrioritiesDao,
    );
  });

  tearDown(() async {
    await db.close();
  });

  Incident incident(String id, {String? reporterName}) => Incident(
    id: id,
    title: 'Pintu terbuka',
    description: 'Deskripsi',
    status: 'submitted',
    priorityId: 'p-urgent',
    reporterUserId: 'guard-1',
    reporterName: reporterName,
    occurredAtDevice: DateTime.utc(2026, 12, 20, 8),
    reportedAtDevice: DateTime.utc(2026, 12, 20, 8),
    idempotencyKey: 'idem-$id',
  );

  test('nama pelapor tersimpan dan terbaca dari cache', () async {
    await local.insertIncident(
      incident('inc-1', reporterName: 'Budi Santoso'),
    );

    final stored = await local.getIncident('inc-1');
    expect(stored?.reporterName, 'Budi Santoso');

    final open = await local.getOpenIncidents();
    expect(open.single.reporterName, 'Budi Santoso');

    final byUser = await local.getIncidentsByUser('guard-1');
    expect(byUser.single.reporterName, 'Budi Santoso');
  });

  test('update mempertahankan nama pelapor baru', () async {
    await local.insertIncident(
      incident('inc-1', reporterName: 'Nama Lama'),
    );
    await local.updateIncident(
      incident('inc-1', reporterName: 'Nama Baru'),
    );

    final stored = await local.getIncident('inc-1');
    expect(stored?.reporterName, 'Nama Baru');
  });
}
