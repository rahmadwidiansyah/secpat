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

IncidentDetail _detail({
  String status = 'submitted',
  bool urgent = true,
  bool canAcknowledge = false,
  bool fromCache = false,
}) =>
    IncidentDetail(
      incident: _incident(status: status),
      isUrgent: urgent,
      canAcknowledge: canAcknowledge,
      fromCache: fromCache,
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

  testWidgets('tombol acknowledge mengikuti canAcknowledge dari server',
      (tester) async {
    await tester.pumpWidget(
      _wrap(IncidentDetailSheet(detail: _detail(canAcknowledge: true))),
    );
    expect(find.text('Akui insiden'), findsOneWidget);

    await tester.pumpWidget(
      _wrap(IncidentDetailSheet(detail: _detail(canAcknowledge: false))),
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

  testWidgets('non-penerima tidak melihat aksi konfirmasi', (tester) async {
    await tester.pumpWidget(
      _wrap(IncidentDetailSheet(detail: _detail(canAcknowledge: false))),
    );

    expect(find.text('Akui insiden'), findsNothing);
    expect(find.text('Bukan penerima · hanya dapat melihat'), findsOneWidget);
  });

  testWidgets('detail menampilkan status dan ack sebagai dua chip', (tester) async {
    await tester.pumpWidget(
      _wrap(
        IncidentDetailSheet(
          detail: _detail(
            status: 'verified',
            canAcknowledge: false,
          ),
        ),
      ),
    );

    expect(find.text('Diterima'), findsOneWidget);
    expect(find.text('Bukan penerima · hanya dapat melihat'), findsOneWidget);
  });

  testWidgets('detail dari cache menampilkan catatan data tersimpan',
      (tester) async {
    await tester.pumpWidget(
      _wrap(IncidentDetailSheet(detail: _detail(fromCache: true))),
    );

    expect(
      find.text(
        'Menampilkan data yang tersimpan. Kronologi dan foto butuh koneksi.',
      ),
      findsOneWidget,
    );
  });
}
