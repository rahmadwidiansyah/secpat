import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';
import 'package:secpat_mobile/features/incident/presentation/screens/incident_feed_screen.dart';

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

Widget _wrap(Widget child) => MaterialApp(
      theme: buildAppTheme(Brightness.dark),
      home: child,
    );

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
    expect(find.text('Data tersimpan di perangkat · dapat belum terbaru'), findsOneWidget);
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

  testWidgets('daftar kosong menampilkan pesan jujur', (tester) async {
    await tester.pumpWidget(_wrap(IncidentFeedScreen(
      loadIncidents: () async => [],
    )));
    await tester.pump();
    await tester.pump();

    expect(find.text('Belum ada laporan insiden.'), findsOneWidget);
  });
}
