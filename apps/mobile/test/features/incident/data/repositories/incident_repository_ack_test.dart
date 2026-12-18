import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:secpat_mobile/core/database/app_database.dart' hide Incident;
import 'package:secpat_mobile/core/sync/local_sequence_generator.dart';
import 'package:secpat_mobile/features/incident/data/datasources/incident_local_datasource.dart';
import 'package:secpat_mobile/features/incident/data/repositories/incident_repository_impl.dart';
import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';

class _MockSequence extends Mock implements LocalSequenceGenerator {}

void main() {
  late AppDatabase db;
  late IncidentLocalDataSource local;
  late IncidentRepositoryImpl repository;
  late _MockSequence sequence;

  setUp(() async {
    db = AppDatabase.forTesting();
    local = IncidentLocalDataSourceImpl(db.incidentsDao, db.incidentPrioritiesDao);
    sequence = _MockSequence();
    when(() => sequence.next()).thenAnswer((_) async => 1);
    repository = IncidentRepositoryImpl(
      local,
      db.outboxDao,
      db.mediaAssetsDao,
      sequence,
    );
    await local.insertIncident(
      Incident(
        id: 'inc-1',
        title: 'Laporan',
        description: 'Deskripsi',
        status: 'submitted',
        reporterUserId: 'guard-1',
        idempotencyKey: 'idem-1',
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('ack hanya mengubah acknowledgement state', () async {
    await repository.acknowledgeIncident('inc-1');

    final row = await db.incidentsDao.getIncident('inc-1');
    expect(row!.status, 'submitted');
    expect(row.acknowledgementState, 'syncing');

    final pending = await db.outboxDao.getPendingOutbox();
    expect(pending, hasLength(1));
    final payload = jsonDecode(pending.single.payloadJson) as Map<String, dynamic>;
    expect(payload['incident_id'], 'inc-1');
    expect(payload.containsKey('status'), isFalse);
  });

  test('ack ganda tidak menambah event outbox kedua', () async {
    await repository.acknowledgeIncident('inc-1');
    await repository.acknowledgeIncident('inc-1');

    expect(await db.outboxDao.getPendingOutbox(), hasLength(1));
  });
}
