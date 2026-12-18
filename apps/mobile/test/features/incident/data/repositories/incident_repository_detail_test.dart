import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:secpat_mobile/core/database/dao/media_assets_dao.dart';
import 'package:secpat_mobile/core/database/dao/outbox_dao.dart';
import 'package:secpat_mobile/core/sync/local_sequence_generator.dart';
import 'package:secpat_mobile/features/incident/data/datasources/incident_local_datasource.dart';
import 'package:secpat_mobile/features/incident/data/datasources/incident_remote_datasource.dart';
import 'package:secpat_mobile/features/incident/data/models/incident_detail.dart';
import 'package:secpat_mobile/features/incident/data/repositories/incident_repository_impl.dart';
import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';

class _MockLocal extends Mock implements IncidentLocalDataSource {}

class _MockRemote extends Mock implements IncidentRemoteDataSource {}

class _MockOutboxDao extends Mock implements OutboxDao {}

class _MockMediaAssetsDao extends Mock implements MediaAssetsDao {}

class _MockSequence extends Mock implements LocalSequenceGenerator {}

Incident _cached() => Incident(
      id: 'i1',
      title: 'Atap bocor',
      description: 'Air menetes',
      status: 'submitted',
      reporterUserId: 'guard-1',
      idempotencyKey: 'idem',
    );

void main() {
  late _MockLocal local;
  late _MockRemote remote;
  late IncidentRepositoryImpl repository;

  setUp(() {
    local = _MockLocal();
    remote = _MockRemote();
    repository = IncidentRepositoryImpl(
      local,
      _MockOutboxDao(),
      _MockMediaAssetsDao(),
      _MockSequence(),
      remoteDataSource: remote,
    );
  });

  test('error server diteruskan tanpa jatuh ke cache', () async {
    when(() => remote.getIncidentDetail('i1')).thenThrow(
      const IncidentDetailRequestException('Detail laporan belum bisa dimuat.'),
    );

    await expectLater(
      repository.getIncidentDetail('i1'),
      throwsA(isA<IncidentDetailRequestException>()),
    );
    verifyNever(() => local.getIncident(any()));
  });

  test('gangguan jaringan jatuh ke cache dan menandai fromCache', () async {
    when(() => remote.getIncidentDetail('i1')).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/api/v1/incidents/i1'),
        type: DioExceptionType.connectionError,
      ),
    );
    when(() => local.getIncident('i1')).thenAnswer((_) async => _cached());

    final detail = await repository.getIncidentDetail('i1');

    expect(detail.fromCache, isTrue);
    expect(detail.incident.title, 'Atap bocor');
    expect(detail.actions, isEmpty);
  });

  test('gangguan jaringan tanpa cache melempar error', () async {
    when(() => remote.getIncidentDetail('i1')).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/api/v1/incidents/i1'),
        type: DioExceptionType.connectionError,
      ),
    );
    when(() => local.getIncident('i1')).thenAnswer((_) async => null);

    await expectLater(
      repository.getIncidentDetail('i1'),
      throwsA(isA<Exception>()),
    );
  });

  test('respons server lengkap dikembalikan apa adanya', () async {
    final detail = IncidentDetail(
      incident: _cached(),
      canAcknowledge: true,
      actions: [
        IncidentActionView(
          id: 'a1',
          type: 'note',
          occurredAt: DateTime.utc(2026, 12, 17),
        ),
      ],
    );
    when(() => remote.getIncidentDetail('i1')).thenAnswer((_) async => detail);

    final result = await repository.getIncidentDetail('i1');

    expect(result.fromCache, isFalse);
    expect(result.canAcknowledge, isTrue);
    expect(result.actions, hasLength(1));
  });
}
