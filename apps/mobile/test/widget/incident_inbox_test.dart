import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/screens/incident_inbox_screen.dart';

void main() {
  testWidgets('urgent inbox shows an unacknowledged incident', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: IncidentInboxScreen()),
    );

    expect(find.text('Inbox Urgent'), findsOneWidget);
    expect(find.text('URGENT'), findsOneWidget);
    expect(find.text('Konfirmasi Sudah Dibaca'), findsOneWidget);

    await tester.tap(find.text('Konfirmasi Sudah Dibaca'));
    await tester.pump();

    expect(
      find.text('Tidak ada laporan urgent yang belum dibaca'),
      findsOneWidget,
    );
  });
}
