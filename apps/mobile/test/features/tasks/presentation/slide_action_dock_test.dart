import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/features/tasks/presentation/widgets/slide_action_dock.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: buildAppTheme(Brightness.dark),
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(width: 360, child: child),
        ),
      ),
    );

void main() {
  testWidgets('menggeser melewati 65% memicu aksi sekali', (tester) async {
    var calls = 0;
    await tester.pumpWidget(_wrap(SlideActionDock(
      label: 'Geser untuk mulai',
      icon: Icons.play_arrow,
      semanticsLabel: 'Mulai tugas',
      onConfirmed: () => calls++,
    )));

    final thumb = find.byKey(SlideActionDock.thumbKey);
    await tester.drag(thumb, const Offset(400, 0));
    await tester.pumpAndSettle();

    expect(calls, 1);
  });

  testWidgets('menggeser sedikit tidak memicu aksi dan thumb kembali',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(_wrap(SlideActionDock(
      label: 'Geser untuk mulai',
      icon: Icons.play_arrow,
      semanticsLabel: 'Mulai tugas',
      onConfirmed: () => calls++,
    )));

    final thumb = find.byKey(SlideActionDock.thumbKey);
    final before = tester.getTopLeft(thumb);
    await tester.drag(thumb, const Offset(40, 0));
    await tester.pumpAndSettle();

    expect(calls, 0);
    expect(tester.getTopLeft(thumb), before);
  });

  testWidgets('tidak menganimasikan posisi thumb saat drag aktif',
      (tester) async {
    await tester.pumpWidget(_wrap(SlideActionDock(
      label: 'Geser untuk mulai',
      icon: Icons.play_arrow,
      semanticsLabel: 'Mulai tugas',
      onConfirmed: () {},
    )));

    final thumb = find.byKey(SlideActionDock.thumbKey);
    final gesture = await tester.startGesture(tester.getCenter(thumb));
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump();

    final positioned = tester.widget<AnimatedPositioned>(
      find.byType(AnimatedPositioned),
    );
    expect(positioned.duration, Duration.zero);

    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('tap pada thumb juga memicu aksi (aksesibilitas)',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(_wrap(SlideActionDock(
      label: 'Geser untuk mulai',
      icon: Icons.play_arrow,
      semanticsLabel: 'Mulai tugas',
      onConfirmed: () => calls++,
    )));

    await tester.tap(find.byKey(SlideActionDock.thumbKey));
    await tester.pump();

    expect(calls, 1);
    expect(find.bySemanticsLabel('Mulai tugas'), findsOneWidget);
  });

  testWidgets('disabled tidak memicu aksi', (tester) async {
    var calls = 0;
    await tester.pumpWidget(_wrap(SlideActionDock(
      label: 'Geser untuk mulai',
      icon: Icons.play_arrow,
      semanticsLabel: 'Mulai tugas',
      enabled: false,
      onConfirmed: () => calls++,
    )));

    final thumb = find.byKey(SlideActionDock.thumbKey);
    await tester.drag(thumb, const Offset(400, 0));
    await tester.tap(thumb);
    await tester.pumpAndSettle();

    expect(calls, 0);
  });
}
