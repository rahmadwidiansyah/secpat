import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/features/incident/data/models/incident_detail.dart';
import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';
import 'package:secpat_mobile/features/incident/presentation/widgets/incident_detail_sheet.dart';

Incident _incident({String status = 'submitted'}) => Incident(
      id: 'i1',
      reportNumber: 'INC-001',
      title: 'Lampu koridor mati',
      description: 'Lampu lantai 1 padam.',
      status: status,
      reporterUserId: 'guard-1',
      idempotencyKey: 'idem',
    );

IncidentDetail _detail({String status = 'submitted', bool urgent = true}) =>
    IncidentDetail(
      incident: _incident(status: status),
      isUrgent: urgent,
      actions: [
        IncidentActionView(
          id: 'a1',
          type: 'note',
          note: 'Sudah dicek',
          actorName: 'Supervisor',
          occurredAt: DateTime.utc(2026, 12, 12, 3),
        ),
      ],
    );

Widget _wrap(Widget child) => MaterialApp(
      theme: buildAppTheme(Brightness.dark),
      home: Scaffold(body: child),
    );

void main() {
  testWidgets('detail menampilkan kronologi read-only tanpa aksi satpam',
      (tester) async {
    await tester.pumpWidget(_wrap(IncidentDetailSheet(detail: _detail())));

    expect(find.text('Kronologi'), findsOneWidget);
    expect(find.text('Sudah dicek'), findsOneWidget);
    expect(find.text('Tambah catatan'), findsNothing);
    expect(find.text('Tandai selesai'), findsNothing);
    expect(find.text('Tindak lanjut ditangani supervisor.'), findsOneWidget);
  });

  testWidgets('tombol acknowledge hanya untuk insiden darurat yang belum diakui',
      (tester) async {
    await tester.pumpWidget(_wrap(IncidentDetailSheet(detail: _detail())));
    expect(find.text('Akui insiden'), findsOneWidget);

    await tester.pumpWidget(
      _wrap(IncidentDetailSheet(detail: _detail(status: 'acknowledged'))),
    );
    expect(find.text('Akui insiden'), findsNothing);
  });

  testWidgets('insiden non-darurat tidak menampilkan tombol acknowledge',
      (tester) async {
    await tester.pumpWidget(
      _wrap(IncidentDetailSheet(detail: _detail(urgent: false))),
    );

    expect(find.text('Akui insiden'), findsNothing);
  });
}
