import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:secpat_mobile/core/widgets/photo_preview.dart';

void main() {
  testWidgets('mengetuk foto membuka pratinjau layar penuh', (tester) async {
    final bytes = img.encodePng(img.Image(width: 2, height: 2));

    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showPhotoPreview(context, bytes: bytes),
            child: const Text('buka'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();

    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('Pratinjau foto'), findsOneWidget);

    await tester.tap(find.byTooltip('Tutup pratinjau'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
  });
}
