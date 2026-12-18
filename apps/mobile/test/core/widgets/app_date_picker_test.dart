import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/core/widgets/app_date_picker.dart';

void main() {
  testWidgets('date picker memilih hari ini, besok, dan kemarin',
      (tester) async {
    DateTime? selected;
    final today = DateUtils.dateOnly(DateTime.now());
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.dark),
        home: Scaffold(
          body: SingleChildScrollView(
            child: AppDatePicker(
              initialDate: DateTime(2026, 12, 18, 10),
              onSelected: (date) => selected = date,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Besok'));
    await tester.pump();
    expect(selected, today.add(const Duration(days: 1)));

    await tester.tap(find.text('Kemarin'));
    await tester.pump();
    expect(selected, today.subtract(const Duration(days: 1)));
  });
}
