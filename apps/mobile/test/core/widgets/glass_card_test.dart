import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/core/widgets/glass_card.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: buildAppTheme(Brightness.dark),
      home: Scaffold(body: child),
    );

void main() {
  testWidgets('renders its child without a backdrop filter by default',
      (tester) async {
    await tester.pumpWidget(_wrap(const GlassCard(child: Text('Isi'))));

    expect(find.text('Isi'), findsOneWidget);
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('only blurs when blurSigma is requested', (tester) async {
    await tester.pumpWidget(
      _wrap(const GlassCard(blurSigma: 12, child: Text('Kaca'))),
    );

    expect(find.byType(BackdropFilter), findsOneWidget);
  });

  testWidgets('tap target stays interactive', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrap(GlassCard(onTap: () => tapped = true, child: const Text('Buka'))),
    );

    await tester.tap(find.text('Buka'));
    expect(tapped, isTrue);
  });
}
