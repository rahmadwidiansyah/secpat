import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/features/shell/presentation/widgets/shell_top_tabs.dart';

void main() {
  Widget harness({
    int selectedIndex = 0,
    ValueChanged<int>? onSelected,
    bool disableAnimations = false,
  }) {
    return MaterialApp(
      theme: buildAppTheme(Brightness.dark),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Scaffold(
          body: ShellTopTabs(
            selectedIndex: selectedIndex,
            onSelected: onSelected ?? (_) {},
          ),
        ),
      ),
    );
  }

  testWidgets('renders both destinations and selected tab semantics',
      (tester) async {
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(harness(selectedIndex: 1));

    expect(find.text('Peta'), findsOneWidget);
    expect(find.text('Tugas'), findsOneWidget);
    final selectedSemantics = tester.getSemantics(find.text('Tugas'));
    expect(selectedSemantics.label, 'Tugas');
    expect(
      selectedSemantics.flagsCollection.isButton,
      isTrue,
    );
    expect(
      selectedSemantics.flagsCollection.isSelected,
      Tristate.isTrue,
    );

    final unselectedSemantics = tester.getSemantics(find.text('Peta'));
    expect(unselectedSemantics.label, 'Peta');
    expect(
      unselectedSemantics.flagsCollection.isButton,
      isTrue,
    );
    expect(
      unselectedSemantics.flagsCollection.isSelected,
      Tristate.isFalse,
    );

    semantics.dispose();
  });

  testWidgets('selected tab uses the accent underline', (tester) async {
    await tester.pumpWidget(harness(selectedIndex: 1));

    final selected = tester.widget<AnimatedContainer>(
      find.ancestor(
        of: find.text('Tugas'),
        matching: find.byType(AnimatedContainer),
      ),
    );
    final decoration = selected.decoration! as BoxDecoration;

    expect(decoration.border!.bottom.color, GlassColors.dark.accent);
    expect(decoration.border!.bottom.width, 2.5);
  });

  testWidgets('tapping Tugas invokes the selected callback', (tester) async {
    int? selectedIndex;
    await tester.pumpWidget(
      harness(onSelected: (index) => selectedIndex = index),
    );

    await tester.tap(find.text('Tugas'));

    expect(selectedIndex, 1);
  });

  testWidgets('disabled animations use zero duration', (tester) async {
    await tester.pumpWidget(harness(disableAnimations: true));

    final containers = tester.widgetList<AnimatedContainer>(
      find.byType(AnimatedContainer),
    );

    expect(containers, everyElement(predicate<AnimatedContainer>(
      (container) => container.duration == Duration.zero,
    )));
  });
}
