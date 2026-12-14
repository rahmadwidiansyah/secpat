import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/emergency/emergency_action_button.dart';
import 'package:secpat_mobile/core/emergency/emergency_call_helper.dart';

void main() {
  testWidgets('menampilkan konfirmasi lalu memanggil nomor darurat',
      (tester) async {
    String? launched;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        appBar: AppBar(actions: [
          EmergencyActionButton(
            helper: EmergencyCallHelper(
              number: '110',
              launch: (uri) async => launched = uri,
            ),
          ),
        ]),
      ),
    ));

    await tester.tap(find.byTooltip('Panggil darurat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Panggil'));
    await tester.pumpAndSettle();

    expect(launched, 'tel:110');
  });
}
