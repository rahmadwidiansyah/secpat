import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:secpat_mobile/features/incident/data/models/incident_detail.dart';
import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';
import 'package:secpat_mobile/features/incident/domain/repositories/incident_repository.dart';
import 'package:secpat_mobile/features/incident/presentation/bloc/incident_bloc.dart';
import 'package:secpat_mobile/features/incident/presentation/screens/urgent_inbox_screen.dart';

class _MockIncidentBloc extends Mock implements IncidentBloc {}

class _MockIncidentRepository extends Mock implements IncidentRepository {}

Incident _makeIncident(String id, String title, String status) {
  return Incident(
    id: id,
    title: title,
    description: 'Deskripsi $title',
    status: status,
    priorityId: 'priority-urgent',
    reporterUserId: 'user-1',
    occurredAtDevice: DateTime.now().toUtc(),
    reportedAtDevice: DateTime.now().toUtc(),
    receivedAtServer: DateTime.now().toUtc(),
    idempotencyKey: id,
  );
}

Widget _wrap(
  IncidentBloc bloc,
  IncidentRepository repository, {
  required Widget child,
}) {
  return RepositoryProvider<IncidentRepository>.value(
    value: repository,
    child: BlocProvider<IncidentBloc>.value(
      value: bloc,
      child: MaterialApp(home: child),
    ),
  );
}

void main() {
  testWidgets(
      'tile tidak menampilkan Konfirmasi dan membuka detail penerima',
      (tester) async {
    final incident = _makeIncident('inc-1', 'Gagal akses gudang', 'submitted');
    final bloc = _MockIncidentBloc();
    final repository = _MockIncidentRepository();
    whenListen(
      bloc,
      Stream<IncidentState>.value(
        IncidentState(
          status: IncidentStatus.loaded,
          urgentIncidents: [incident],
        ),
      ),
      initialState: const IncidentState(),
    );
    when(() => repository.getIncidentDetail('inc-1')).thenAnswer(
      (_) async => IncidentDetail(
        incident: incident,
        isUrgent: true,
        canAcknowledge: false,
      ),
    );

    await tester.pumpWidget(
      _wrap(bloc, repository, child: const UrgentInboxScreen()),
    );
    await tester.pump();

    expect(find.text('Gagal akses gudang'), findsOneWidget);
    expect(find.text('URGENT'), findsOneWidget);
    expect(find.text('Konfirmasi'), findsNothing);

    await tester.tap(find.text('Gagal akses gudang'));
    await tester.pumpAndSettle();

    expect(find.text('Bukan penerima · hanya dapat melihat'), findsOneWidget);
  });

  testWidgets('menampilkan state kosong saat tidak ada insiden urgent',
      (tester) async {
    final bloc = _MockIncidentBloc();
    whenListen(
      bloc,
      Stream<IncidentState>.value(
        const IncidentState(status: IncidentStatus.loaded),
      ),
      initialState: const IncidentState(),
    );

    await tester.pumpWidget(
      _wrap(
        bloc,
        _MockIncidentRepository(),
        child: const UrgentInboxScreen(),
      ),
    );
    await tester.pump();

    expect(find.text('Tidak ada insiden urgent'), findsOneWidget);
  });
}
