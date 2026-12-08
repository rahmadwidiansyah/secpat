import 'package:flutter_test/flutter_test.dart';

import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';
import 'package:secpat_mobile/features/incident/domain/usecases/acknowledge_incident_usecase.dart';
import 'package:secpat_mobile/features/incident/domain/usecases/get_urgent_incidents_usecase.dart';
import 'package:secpat_mobile/features/incident/domain/usecases/pull_urgent_incidents_usecase.dart';
import 'package:secpat_mobile/features/incident/presentation/bloc/incident_bloc.dart';

class _FakePullUrgentIncidentsUseCase implements PullUrgentIncidentsUseCase {
  bool shouldFail = false;
  int callCount = 0;

  @override
  Future<void> call() async {
    callCount++;
    if (shouldFail) {
      throw Exception('offline');
    }
  }
}

class _FakeAcknowledgeIncidentUseCase implements AcknowledgeIncidentUseCase {
  final List<String> acknowledgedIds = [];
  final _FakeGetUrgentIncidentsUseCase? getUseCase;

  _FakeAcknowledgeIncidentUseCase({this.getUseCase});

  @override
  Future<void> call(String incidentId) async {
    acknowledgedIds.add(incidentId);
    // Simulasikan: setelah acknowledged, insiden tidak lagi terbuka.
    getUseCase?.localIncidents.clear();
  }
}

class _FakeGetUrgentIncidentsUseCase implements GetUrgentIncidentsUseCase {
  List<Incident> localIncidents = [];

  @override
  Future<List<Incident>> call() async {
    return List<Incident>.from(localIncidents);
  }
}

Incident makeIncident(String id, {String title = 'Insiden'}) {
  return Incident(
    id: id,
    reportNumber: id,
    title: title,
    description: 'Deskripsi $title',
    status: 'submitted',
    priorityId: 'priority-urgent',
    reporterUserId: 'user-1',
    occurredAtDevice: DateTime.now().toUtc(),
    reportedAtDevice: DateTime.now().toUtc(),
    receivedAtServer: DateTime.now().toUtc(),
    idempotencyKey: id,
  );
}

void main() {
  test('LoadUrgentIncidents tampil data lokal meski pull gagal', () async {
    final pullUseCase = _FakePullUrgentIncidentsUseCase()..shouldFail = true;
    final getUseCase = _FakeGetUrgentIncidentsUseCase()
      ..localIncidents = [makeIncident('local-1')];

    final bloc = IncidentBloc(
      pullUrgentIncidentsUseCase: pullUseCase,
      acknowledgeIncidentUseCase: _FakeAcknowledgeIncidentUseCase(),
      getUrgentIncidentsUseCase: getUseCase,
    );
    addTearDown(bloc.close);

    // Subscribe sebelum add agar menangkap seluruh emisi.
    final stream = bloc.stream;
    bloc.add(const LoadUrgentIncidents());

    await expectLater(
      stream,
      emitsInOrder([
        // Emit pertama: data lokal sudah termuat (offline-first).
        isA<IncidentState>()
            .having((s) => s.status, 'status', IncidentStatus.loaded)
            .having((s) => s.urgentIncidents, 'urgentIncidents', hasLength(1)),
        // Emit kedua: pull gagal, tetap loaded dengan errorMessage.
        isA<IncidentState>().having(
          (s) => s.status,
          'status',
          IncidentStatus.loaded,
        ),
      ]),
    );

    expect(bloc.state.urgentIncidents.first.id, 'local-1');
    expect(bloc.state.errorMessage, isNotNull);
    expect(pullUseCase.callCount, 1);
  });

  test('AcknowledgeIncident memanggil use case lalu muat ulang lokal',
      () async {
    final pullUseCase = _FakePullUrgentIncidentsUseCase();
    final getUseCase = _FakeGetUrgentIncidentsUseCase()
      ..localIncidents = [makeIncident('local-1')];
    final ackUseCase = _FakeAcknowledgeIncidentUseCase(getUseCase: getUseCase);

    final bloc = IncidentBloc(
      pullUrgentIncidentsUseCase: pullUseCase,
      acknowledgeIncidentUseCase: ackUseCase,
      getUrgentIncidentsUseCase: getUseCase,
    );
    addTearDown(bloc.close);

    final stream = bloc.stream;
    bloc.add(AcknowledgeIncident('local-1'));

    await expectLater(
      stream,
      emits(isA<IncidentState>()
          .having((s) => s.status, 'status', IncidentStatus.loaded)),
    );

    expect(ackUseCase.acknowledgedIds, ['local-1']);
    expect(bloc.state.urgentIncidents, isEmpty);
  });

  test('RefreshUrgentIncidents memicu pull ulang', () async {
    final pullUseCase = _FakePullUrgentIncidentsUseCase();
    final getUseCase = _FakeGetUrgentIncidentsUseCase();

    final bloc = IncidentBloc(
      pullUrgentIncidentsUseCase: pullUseCase,
      acknowledgeIncidentUseCase: _FakeAcknowledgeIncidentUseCase(),
      getUrgentIncidentsUseCase: getUseCase,
    );
    addTearDown(bloc.close);

    final stream = bloc.stream;
    bloc.add(const RefreshUrgentIncidents());

    await expectLater(
      stream,
      emitsInOrder([
        isA<IncidentState>()
            .having((s) => s.status, 'status', IncidentStatus.loading),
        isA<IncidentState>()
            .having((s) => s.status, 'status', IncidentStatus.loaded)
            .having((s) => s.errorMessage, 'errorMessage', isNull),
      ]),
    );

    expect(pullUseCase.callCount, 1);
  });
}
