import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/widgets/app_state_views.dart';

void main() {
  testWidgets('EmptyView shows the message and an optional action',
      (tester) async {
    var tapped = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: EmptyView(
          title: 'Tidak ada jadwal',
          message: 'Jadwal akan muncul di sini.',
          action: FilledButton(
            onPressed: () => tapped = true,
            child: const Text('Muat ulang'),
          ),
        ),
      ),
    ));

    expect(find.text('Tidak ada jadwal'), findsOneWidget);
    expect(find.text('Jadwal akan muncul di sini.'), findsOneWidget);

    await tester.tap(find.text('Muat ulang'));
    expect(tapped, isTrue);
  });

  testWidgets('ErrorView exposes a retry action', (tester) async {
    var retried = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ErrorView(
          message: 'Tidak bisa memuat.',
          onRetry: () => retried = true,
        ),
      ),
    ));

    expect(find.text('Tidak bisa memuat.'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    expect(retried, isTrue);
  });

  testWidgets('LoadingList announces its message', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: LoadingList(message: 'Memuat jadwal...')),
    ));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Memuat jadwal...'), findsOneWidget);
  });
}
