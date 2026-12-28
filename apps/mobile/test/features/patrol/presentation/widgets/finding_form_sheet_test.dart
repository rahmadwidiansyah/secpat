import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/features/patrol/presentation/widgets/finding_form_sheet.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: buildAppTheme(Brightness.dark),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('chip urgensi darurat memakai warna bahaya', (tester) async {
    await tester.pumpWidget(
      _wrap(
        FindingUrgencyChip(
          urgency: 'urgent',
          label: 'Darurat',
          selected: true,
          onSelected: (_) {},
        ),
      ),
    );

    final glass = GlassColors.of(tester.element(find.byType(ChoiceChip)));
    final chip = tester.widget<ChoiceChip>(find.byType(ChoiceChip));
    expect(chip.selectedColor, glass.dangerBg);
    expect(chip.labelStyle?.color, glass.danger);
    expect(chip.side?.color, glass.dangerBorder);
  });

  testWidgets('chip urgensi biasa tidak memakai warna bahaya', (tester) async {
    await tester.pumpWidget(
      _wrap(
        FindingUrgencyChip(
          urgency: 'medium',
          label: 'Sedang',
          selected: false,
          onSelected: (_) {},
        ),
      ),
    );

    final chip = tester.widget<ChoiceChip>(find.byType(ChoiceChip));
    expect(chip.selectedColor, isNull);
    expect(chip.labelStyle, isNull);
  });
}
