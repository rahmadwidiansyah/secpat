import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/features/map/domain/map_models.dart';
import 'package:secpat_mobile/features/map/domain/map_projection.dart';
import 'package:secpat_mobile/features/map/domain/site_layout.dart';
import 'package:secpat_mobile/features/map/presentation/site_map_controller.dart';
import 'package:secpat_mobile/features/map/presentation/widgets/site_map_view.dart';

const _viewport = Size(400, 600);

MapSnapshot _snapshot() => const MapSnapshot(
      layout: SiteLayout(
        id: 'test',
        title: 'Test',
        subtitle: '',
        bounds: PlanBounds(minX: -200, minY: -200, maxX: 200, maxY: 200),
      ),
    );

Widget _wrap(SiteMapController controller) => MaterialApp(
      theme: buildAppTheme(Brightness.dark),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: _viewport.width,
            height: _viewport.height,
            child: SiteMapView(controller: controller),
          ),
        ),
      ),
    );

SiteMapController _controller() {
  final controller = SiteMapController.forTesting(_snapshot());
  controller
    ..setZoom(1)
    ..setYaw(0);
  return controller;
}

void main() {
  testWidgets('cubit dua jari zoom berpusat di titik fokus tanpa tilt',
      (tester) async {
    final controller = _controller();
    await tester.pumpWidget(_wrap(controller));
    await tester.pump();

    final topLeft = tester.getTopLeft(find.byType(SiteMapView));
    const localFocal = Offset(270, 210);
    final focal = topLeft + localFocal;
    final anchor = controller.planAtScreen(localFocal)!;
    final pitchBefore = controller.camera.pitch;
    final yawBefore = controller.camera.yaw;

    final first = await tester.startGesture(focal - const Offset(40, 0), pointer: 1);
    final second = await tester.startGesture(focal + const Offset(40, 0), pointer: 2);
    await tester.pump();
    await first.moveBy(const Offset(-50, 0));
    await second.moveBy(const Offset(50, 0));
    await tester.pump();
    await first.moveBy(const Offset(-10, 0));
    await second.moveBy(const Offset(10, 0));
    await tester.pump();

    expect(controller.camera.zoom, greaterThan(1.4));
    expect(controller.camera.pitch, closeTo(pitchBefore, 1e-6));
    expect(controller.camera.yaw, closeTo(yawBefore, 1e-6));

    final projected = projectPoint(
      plan: anchor,
      camera: controller.camera,
      size: _viewport,
    );
    expect(projected.dx, closeTo(localFocal.dx, 1.5));
    expect(projected.dy, closeTo(localFocal.dy, 1.5));

    await first.up();
    await second.up();
    await tester.pump();
  });

  testWidgets('putar dua jari memutar peta tanpa mengubah tilt', (tester) async {
    final controller = _controller();
    await tester.pumpWidget(_wrap(controller));
    await tester.pump();

    final topLeft = tester.getTopLeft(find.byType(SiteMapView));
    const localFocal = Offset(200, 300);
    final focal = topLeft + localFocal;
    final pitchBefore = controller.camera.pitch;
    final zoomBefore = controller.camera.zoom;

    const radius = 60.0;
    final first = await tester.startGesture(
      focal + const Offset(-radius, 0),
      pointer: 1,
    );
    final second = await tester.startGesture(
      focal + const Offset(radius, 0),
      pointer: 2,
    );
    await tester.pump();

    // Putar 90 derajat dalam beberapa langkah kecil dengan jari tetap di busur.
    for (var step = 1; step <= 6; step++) {
      final angle = step * math.pi / 12;
      await first.moveTo(
        focal + Offset(-radius * math.cos(angle), -radius * math.sin(angle)),
      );
      await second.moveTo(
        focal + Offset(radius * math.cos(angle), radius * math.sin(angle)),
      );
      await tester.pump();
    }

    expect(controller.camera.yaw.abs(), greaterThan(0.4));
    expect(controller.camera.pitch, closeTo(pitchBefore, 1e-6));
    expect(controller.camera.zoom, closeTo(zoomBefore, 0.15));

    await first.up();
    await second.up();
    await tester.pump();
  });

  testWidgets('geser vertikal dua jari mengubah tilt, bukan zoom atau pan',
      (tester) async {
    final controller = _controller();
    await tester.pumpWidget(_wrap(controller));
    await tester.pump();

    final topLeft = tester.getTopLeft(find.byType(SiteMapView));
    const localFocal = Offset(200, 350);
    final focal = topLeft + localFocal;
    final pitchBefore = controller.camera.pitch;
    final zoomBefore = controller.camera.zoom;
    final panXBefore = controller.camera.panX;

    final first = await tester.startGesture(focal - const Offset(50, 0), pointer: 1);
    final second = await tester.startGesture(focal + const Offset(50, 0), pointer: 2);
    await tester.pump();
    for (var step = 0; step < 4; step++) {
      await first.moveBy(const Offset(0, -25));
      await second.moveBy(const Offset(0, -25));
      await tester.pump();
    }

    expect(controller.camera.pitch, greaterThan(pitchBefore + 0.2));
    expect(controller.camera.zoom, closeTo(zoomBefore, 1e-6));
    expect(controller.camera.panX, closeTo(panXBefore, 1e-6));

    await first.up();
    await second.up();
    await tester.pump();
  });

  testWidgets('geser satu jari menggeser peta mengikuti jari', (tester) async {
    final controller = _controller();
    await tester.pumpWidget(_wrap(controller));
    await tester.pump();

    final topLeft = tester.getTopLeft(find.byType(SiteMapView));
    const localStart = Offset(180, 280);
    final start = topLeft + localStart;
    final anchor = controller.planAtScreen(localStart)!;
    final panBefore = Offset(controller.camera.panX, controller.camera.panY);

    final gesture = await tester.startGesture(start, pointer: 1);
    await tester.pump();
    // Move pertama melewati touch slop; dua move berikutnya menggeser peta.
    await gesture.moveBy(const Offset(30, 20));
    await tester.pump();
    await gesture.moveBy(const Offset(30, 20));
    await tester.pump();
    await gesture.moveBy(const Offset(20, 10));
    await tester.pump();
    await gesture.up();
    await tester.pump();

    final panAfter = Offset(controller.camera.panX, controller.camera.panY);
    expect(panAfter.dx - panBefore.dx, closeTo(50, 4));
    expect(panAfter.dy - panBefore.dy, closeTo(30, 4));

    final projected = projectPoint(
      plan: anchor,
      camera: controller.camera,
      size: _viewport,
    );
    expect(projected.dx, closeTo(localStart.dx + 50, 4));
    expect(projected.dy, closeTo(localStart.dy + 30, 4));
  });

  testWidgets('melepas satu jari me-rebaseline dan lanjut pan tanpa lompatan',
      (tester) async {
    final controller = _controller();
    await tester.pumpWidget(_wrap(controller));
    await tester.pump();

    final topLeft = tester.getTopLeft(find.byType(SiteMapView));
    const localFocal = Offset(200, 300);
    final focal = topLeft + localFocal;

    final first = await tester.startGesture(focal - const Offset(40, 0), pointer: 1);
    final second = await tester.startGesture(focal + const Offset(40, 0), pointer: 2);
    await tester.pump();
    await first.moveBy(const Offset(-30, 0));
    await second.moveBy(const Offset(30, 0));
    await tester.pump();
    final zoomAfterPinch = controller.camera.zoom;
    expect(zoomAfterPinch, greaterThan(1.2));

    await second.up();
    await tester.pump();
    final zoomAfterRelease = controller.camera.zoom;

    // Move pertama setelah jari dilepas memulai baseline baru; move kedua
    // menggeser peta. Tidak boleh ada lompatan zoom.
    await first.moveBy(const Offset(25, 0));
    await tester.pump();
    final panXAfterRebase = controller.camera.panX;
    expect(controller.camera.zoom, closeTo(zoomAfterRelease, 1e-6));

    await first.moveBy(const Offset(25, 0));
    await tester.pump();
    await first.up();
    await tester.pump();

    expect(controller.camera.zoom, closeTo(zoomAfterRelease, 1e-6));
    expect(controller.camera.panX, greaterThan(panXAfterRebase + 10));
  });
}
