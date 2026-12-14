import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/incident/presentation/widgets/incident_detail_error.dart';

void main() {
  testWidgets('menampilkan pesan ramah dan tombol coba lagi', (tester) async {
    var retried = 0;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () =>
                showIncidentDetailError(context, onRetry: () => retried++),
            child: const Text('munculkan'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('munculkan'));
    await tester.pumpAndSettle();

    expect(
      find.text('Detail insiden belum bisa dimuat. Periksa koneksi lalu coba lagi.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(retried, 1);
  });
}
