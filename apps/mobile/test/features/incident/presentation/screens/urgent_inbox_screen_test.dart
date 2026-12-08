import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';
import 'package:secpat_mobile/features/incident/presentation/bloc/incident_bloc.dart';
import 'package:secpat_mobile/features/incident/presentation/screens/urgent_inbox_screen.dart';

class _MockIncidentBloc extends Mock implements IncidentBloc {}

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

Widget _wrap(IncidentBloc bloc, {required Widget child}) {
  return BlocProvider<IncidentBloc>.value(
    value: bloc,
    child: MaterialApp(home: child),
  );
}

void main() {
  testWidgets(
      'menampilkan daftar insiden urgent dengan tombol Konfirmasi dan memvalidasi add AcknowledgeIncident',
      (tester) async {
    final incident = _makeIncident('inc-1', 'Gagal akses gudang', 'submitted');
    final bloc = _MockIncidentBloc();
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

    await tester.pumpWidget(_wrap(bloc, child: const UrgentInboxScreen()));
    await tester.pump();

    expect(find.text('Gagal akses gudang'), findsOneWidget);
    expect(find.text('URGENT'), findsOneWidget);
    expect(find.text('Konfirmasi'), findsOneWidget);

    await tester.tap(find.text('Konfirmasi'));
    await tester.pump();

    verify(
      () => bloc.add(AcknowledgeIncident('inc-1')),
    ).called(1);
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

    await tester.pumpWidget(_wrap(bloc, child: const UrgentInboxScreen()));
    await tester.pump();

    expect(find.text('Tidak ada insiden urgent'), findsOneWidget);
  });
}
