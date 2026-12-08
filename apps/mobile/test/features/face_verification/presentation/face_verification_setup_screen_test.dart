import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/face_verification/presentation/screens/face_verification_setup_screen.dart';

void main() {
  testWidgets('keeps enrollment disabled when the model asset is missing', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: FaceVerificationSetupScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Verifikasi belum tersedia'), findsOneWidget);
    expect(
      find.textContaining('Model face embedding yang tervalidasi belum disertakan'),
      findsOneWidget,
    );
    expect(find.text('Mulai enrollment'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
  });
}
