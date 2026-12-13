import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/widgets/status_chip.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('renders an icon and the label for every status', (tester) async {
    for (final status in AppStatus.values) {
      await tester.pumpWidget(_wrap(StatusChip(label: status.name, status: status)));
      expect(find.text(status.name), findsOneWidget);
      expect(find.byType(Icon), findsOneWidget);
    }
  });

  testWidgets('exposes a semantic label combining text and status',
      (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_wrap(
      const StatusChip(label: 'Aktif', status: AppStatus.success),
    ));

    expect(
      find.bySemanticsLabel('Aktif, status success'),
      findsOneWidget,
    );
    handle.dispose();
  });
}
