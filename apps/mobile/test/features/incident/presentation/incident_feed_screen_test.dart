import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/features/incident/data/models/incident_detail.dart';
import 'package:secpat_mobile/features/incident/data/repositories/sos_repository.dart';
import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';
import 'package:secpat_mobile/features/incident/domain/repositories/incident_repository.dart';
import 'package:secpat_mobile/features/incident/presentation/bloc/incident_bloc.dart';
import 'package:secpat_mobile/features/incident/presentation/screens/incident_feed_screen.dart';

class _MockIncidentBloc extends Mock implements IncidentBloc {}

class _MockIncidentRepository extends Mock implements IncidentRepository {}

class _MockSosRepository extends Mock implements SosRepository {}

Incident _incident(
  String id, {
  required String status,
  String? priorityId,
  String title = 'Insiden',
}) =>
    Incident(
      id: id,
      reportNumber: 'INC-$id',
      title: title,
      description: 'Deskripsi $id',
      status: status,
      priorityId: priorityId,
      reporterUserId: 'guard-1',
      idempotencyKey: 'idem-$id',
    );

Widget _wrap(
  Widget child, {
  IncidentBloc? bloc,
  IncidentRepository? repository,
  SosRepository? sos,
}) {
  Widget result = MaterialApp(
    theme: buildAppTheme(Brightness.dark),
    home: child,
  );
  if (bloc != null) {
    result = BlocProvider<IncidentBloc>.value(value: bloc, child: result);
  }
  if (repository != null) {
    result = RepositoryProvider<IncidentRepository>.value(
      value: repository,
      child: result,
    );
  }
  if (sos != null) {
    result = RepositoryProvider<SosRepository>.value(value: sos, child: result);
  }
  return result;
}

void main() {
  test('filter memisahkan darurat, proses, dan selesai', () {
    final items = [
      _incident('a', status: 'submitted', priorityId: 'u'),
      _incident('b', status: 'in_progress', priorityId: 'n'),
      _incident('c', status: 'resolved', priorityId: 'n'),
      _incident('d', status: 'acknowledged', priorityId: 'n'),
    ];

    expect(
      applyIncidentFilter(items, IncidentFilter.urgent, urgentPriorityIds: {'u'})
          .map((e) => e.id),
      ['a'],
    );
    expect(
      applyIncidentFilter(items, IncidentFilter.inProgress).map((e) => e.id),
      ['b'],
    );
    expect(
      applyIncidentFilter(items, IncidentFilter.resolved).map((e) => e.id),
      ['c'],
    );
    expect(
      applyIncidentFilter(items, IncidentFilter.all).map((e) => e.id),
      ['a', 'b', 'c', 'd'],
    );
  });

  testWidgets('offline menampilkan data lokal, bukan layar kosong',
      (tester) async {
    await tester.pumpWidget(_wrap(IncidentFeedScreen(
      loadIncidents: () async => throw Exception('offline'),
      loadCachedIncidents: () async => [
        _incident('lokal', status: 'submitted', title: 'Lampu koridor mati'),
      ],
    )));
    await tester.pump();
    await tester.pump();

    expect(find.text('Lampu koridor mati'), findsOneWidget);
    expect(find.text('Data tersimpan di perangkat · dapat belum terbaru'),
        findsOneWidget);
  });

  testWidgets('pill filter menyaring daftar di layar', (tester) async {
    await tester.pumpWidget(_wrap(IncidentFeedScreen(
      urgentPriorityIds: const {'u'},
      loadIncidents: () async => [
        _incident('a', status: 'submitted', priorityId: 'u', title: 'Darurat A'),
        _incident('b', status: 'resolved', priorityId: 'n', title: 'Selesai B'),
      ],
    )));
    await tester.pump();
    await tester.pump();

    expect(find.text('Darurat A'), findsOneWidget);
    expect(find.text('Selesai B'), findsOneWidget);

    await tester.tap(find.text('Darurat'));
    await tester.pump();

    expect(find.text('Darurat A'), findsOneWidget);
    expect(find.text('Selesai B'), findsNothing);
  });

  testWidgets('id prioritas urgensi dimuat dari repository', (tester) async {
    final repository = _MockIncidentRepository();
    when(() => repository.getPriorities()).thenAnswer(
      (_) async => [
        IncidentPriority(
          id: 'u',
          code: 'urgent',
          name: 'Darurat',
          sortOrder: 1,
          createdAt: DateTime.utc(2026),
        ),
      ],
    );

    await tester.pumpWidget(
      _wrap(
        IncidentFeedScreen(
          initialFilter: IncidentFilter.urgent,
          loadIncidents: () async => [
            _incident('a', status: 'submitted', priorityId: 'u', title: 'Darurat A'),
            _incident('b', status: 'submitted', priorityId: 'n', title: 'Normal B'),
          ],
        ),
        repository: repository,
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Darurat A'), findsOneWidget);
    expect(find.text('Normal B'), findsNothing);
    final chip = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'Darurat'),
    );
    expect(chip.selected, isTrue);
  });

  testWidgets('filter Darurat dari header langsung menampilkan darurat',
      (tester) async {
    await tester.pumpWidget(_wrap(IncidentFeedScreen(
      initialFilter: IncidentFilter.urgent,
      urgentPriorityIds: const {'u'},
      loadIncidents: () async => [
        _incident('a', status: 'submitted', priorityId: 'u', title: 'Darurat A'),
        _incident('b', status: 'resolved', priorityId: 'n', title: 'Selesai B'),
      ],
    )));
    await tester.pump();
    await tester.pump();

    expect(find.text('Darurat A'), findsOneWidget);
    expect(find.text('Selesai B'), findsNothing);
    expect(find.text('DARURAT'), findsOneWidget);
  });

  testWidgets('tombol SOS memakai dialog konfirmasi', (tester) async {
    await tester.pumpWidget(
      _wrap(
        IncidentFeedScreen(loadIncidents: () async => []),
        sos: _MockSosRepository(),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('SOS'), findsOneWidget);
    await tester.tap(find.text('SOS'));
    await tester.pumpAndSettle();

    expect(find.text('Panggil Posko (SOS)'), findsOneWidget);
    expect(find.text('Kirim SOS'), findsOneWidget);
    expect(find.text('Batal'), findsOneWidget);
  });

  testWidgets('tile darurat membuka detail penerima tanpa teks Konfirmasi',
      (tester) async {
    final incident = _incident(
      'inc-1',
      status: 'submitted',
      priorityId: 'priority-urgent',
      title: 'Gagal akses gudang',
    );
    final bloc = _MockIncidentBloc();
    whenListen(
      bloc,
      Stream<IncidentState>.value(
        IncidentState(
          status: IncidentStatus.loaded,
          urgentIncidents: [incident],
        ),
      ),
      initialState: const IncidentState(status: IncidentStatus.loaded),
    );
    final repository = _MockIncidentRepository();
    when(() => repository.getPriorities()).thenAnswer((_) async => []);
    when(() => repository.getIncidentDetail('inc-1')).thenAnswer(
      (_) async => IncidentDetail(
        incident: incident,
        isUrgent: true,
        canAcknowledge: false,
      ),
    );

    await tester.pumpWidget(
      _wrap(
        const IncidentFeedScreen(initialFilter: IncidentFilter.urgent),
        bloc: bloc,
        repository: repository,
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Gagal akses gudang'), findsOneWidget);
    expect(find.text('DARURAT'), findsOneWidget);
    expect(find.textContaining('Konfirmasi'), findsNothing);

    await tester.tap(find.text('Gagal akses gudang'));
    await tester.pumpAndSettle();

    expect(find.text('Bukan penerima · hanya dapat melihat'), findsOneWidget);
  });

  testWidgets('konfirmasi insiden memakai alur IncidentBloc', (tester) async {
    final incident = _incident(
      'inc-1',
      status: 'submitted',
      priorityId: 'u',
      title: 'Kebakaran dapur',
    );
    final bloc = _MockIncidentBloc();
    whenListen(
      bloc,
      Stream<IncidentState>.value(const IncidentState()),
      initialState: const IncidentState(),
    );
    final repository = _MockIncidentRepository();
    when(() => repository.getPriorities()).thenAnswer((_) async => []);
    when(() => repository.getIncidentDetail('inc-1')).thenAnswer(
      (_) async => IncidentDetail(
        incident: incident,
        isUrgent: true,
        canAcknowledge: true,
      ),
    );

    await tester.pumpWidget(
      _wrap(
        IncidentFeedScreen(
          loadIncidents: () async => [incident],
          urgentPriorityIds: const {'u'},
        ),
        bloc: bloc,
        repository: repository,
      ),
    );
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('Kebakaran dapur'));
    await tester.pumpAndSettle();
    expect(find.text('Akui insiden'), findsOneWidget);

    await tester.tap(find.text('Akui insiden'));
    await tester.pump();

    verify(() => bloc.add(const AcknowledgeIncident('inc-1'))).called(1);
  });

  testWidgets('daftar kosong menampilkan pesan jujur', (tester) async {
    await tester.pumpWidget(_wrap(IncidentFeedScreen(
      loadIncidents: () async => [],
    )));
    await tester.pump();
    await tester.pump();

    expect(find.text('Belum ada laporan insiden.'), findsOneWidget);
  });

  testWidgets('filter darurat kosong memakai pesan khusus', (tester) async {
    await tester.pumpWidget(_wrap(IncidentFeedScreen(
      initialFilter: IncidentFilter.urgent,
      loadIncidents: () async => [],
    )));
    await tester.pump();
    await tester.pump();

    expect(find.text('Tidak ada laporan darurat.'), findsOneWidget);
  });
}
