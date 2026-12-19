import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/map/domain/map_models.dart';
import 'package:secpat_mobile/features/map/domain/map_projection.dart';
import 'package:secpat_mobile/features/map/domain/site_layout.dart';
import 'package:secpat_mobile/features/map/presentation/site_map_controller.dart';

MapSnapshot _snapshot() => const MapSnapshot(
      layout: SiteLayout(
        id: 'tvri',
        title: 'TVRI',
        subtitle: '',
        bounds: PlanBounds(minX: -240, minY: -320, maxX: 240, maxY: 320),
      ),
    );

void main() {
  test('viewport pertama membingkai seluruh kompleks', () {
    final controller = SiteMapController.forTesting(_snapshot());

    controller.updateViewport(const Size(400, 700));

    expect(controller.camera.zoom, lessThan(1));
    expect(controller.camera.zoom, greaterThanOrEqualTo(0.65));
    expect(controller.camera.panX, 0);
    expect(controller.camera.panY, 0);
  });

  test('focusPlan memusatkan kamera ke titik plan', () {
    final controller = SiteMapController.forTesting(_snapshot());
    controller.updateViewport(const Size(400, 700));
    controller.focusPlan(const Offset(120, -60), zoom: 2);

    final screen = projectPoint(
      plan: const Offset(120, -60),
      camera: controller.camera,
      size: const Size(400, 700),
    );

    expect(screen.dx, closeTo(200, 0.5));
    expect(screen.dy, closeTo(350, 0.5));
  });

  test('gestur pengguna menghentikan auto-fit saat viewport berubah', () {
    final controller = SiteMapController.forTesting(_snapshot());
    controller.updateViewport(const Size(400, 700));
    controller.panBy(const Offset(40, 0));
    final zoom = controller.camera.zoom;

    controller.updateViewport(const Size(320, 500));

    expect(controller.camera.zoom, zoom);
  });

  test('gestur dua jari mengubah zoom dan tilt 2D-3D', () {
    final controller = SiteMapController.forTesting(_snapshot());
    controller.updateViewport(const Size(400, 700));
    controller.setZoom(1);
    controller.setYaw(0.4);
    controller.tiltBy(-2.5);

    expect(controller.camera.zoom, 1);
    expect(controller.camera.yaw, 0.4);
    expect(controller.camera.is3D, isTrue);
    expect(controller.camera.pitch, lessThan(0.74));

    controller.tiltBy(2.5);

    expect(controller.camera.is3D, isFalse);
  });

  test('default satelit dengan desain sembunyi dan siklus layer lengkap', () {
    final controller = SiteMapController.forTesting(_snapshot());

    expect(controller.layer, MapLayer.satellite);
    expect(controller.showDesign, isFalse);
    expect(controller.satelliteTiles, isEmpty);

    controller.toggleLayer();
    expect(controller.layer, MapLayer.terrain);

    controller.toggleLayer();
    expect(controller.layer, MapLayer.schematic);

    controller.toggleLayer();
    expect(controller.layer, MapLayer.satellite);
  });

  test('zoom out maksimum bisa melewati framing compound untuk latar konteks', () {
    final controller = SiteMapController.forTesting(_snapshot());
    controller.updateViewport(const Size(360, 780));
    final fitZoom = controller.camera.zoom;

    controller.setZoom(0.001);

    expect(controller.camera.zoom, lessThan(fitZoom));
    expect(controller.camera.zoom, closeTo(0.006, 1e-9));
  });

  test('atur ulang mengembalikan framing otomatis', () {
    final controller = SiteMapController.forTesting(_snapshot());
    controller.updateViewport(const Size(400, 700));
    controller.setZoom(1.8);
    expect(controller.camera.zoom, 1.8);

    controller.resetCamera();

    expect(controller.camera.zoom, lessThan(1));
  });

  test('gesture gabungan menerapkan zoom, rotasi, tilt, dan pan sekali', () {
    final controller = SiteMapController.forTesting(_snapshot());
    controller.updateViewport(const Size(400, 700));
    controller.setZoom(1);
    controller.setYaw(0);
    final panX = controller.camera.panX;
    final panY = controller.camera.panY;

    controller.applyGesture(
      zoom: 2,
      yaw: 0.3,
      tiltDelta: -0.5,
      pan: const Offset(10, 20),
    );

    expect(controller.camera.zoom, 2);
    expect(controller.camera.yaw, 0.3);
    expect(controller.camera.is3D, isTrue);
    expect(controller.camera.pitch, lessThan(1.2));
    expect(controller.camera.panX, isNot(panX));
    expect(controller.camera.panY, isNot(panY));
  });

  test('gesture ber-anchor mempertahankan titik di bawah jari saat zoom dan rotasi',
      () {
    final controller = SiteMapController.forTesting(_snapshot());
    const size = Size(400, 700);
    controller.updateViewport(size);
    controller.setZoom(1);
    controller.setYaw(0);
    const focal = Offset(280, 230);
    final anchor = controller.planAtScreen(focal)!;

    controller.applyGesture(
      zoom: 1.8,
      yaw: 0.35,
      anchorPlan: anchor,
      anchorScreen: focal,
    );

    final projected = projectPoint(
      plan: anchor,
      camera: controller.camera,
      size: size,
    );
    expect(projected.dx, closeTo(focal.dx, 0.5));
    expect(projected.dy, closeTo(focal.dy, 0.5));
    expect(controller.camera.zoom, 1.8);
    expect(controller.camera.yaw, 0.35);
  });

  test('gesture tilt ber-anchor menjaga titik fokus dan mengubah pitch', () {
    final controller = SiteMapController.forTesting(_snapshot());
    const size = Size(400, 700);
    controller.updateViewport(size);
    controller.setZoom(1);
    controller.setYaw(0);
    const focal = Offset(260, 280);
    final anchor = controller.planAtScreen(focal)!;
    final pitchBefore = controller.camera.pitch;

    controller.applyGesture(
      pitch: pitchBefore + 0.3,
      anchorPlan: anchor,
      anchorScreen: focal,
    );

    final projected = projectPoint(
      plan: anchor,
      camera: controller.camera,
      size: size,
    );
    expect(projected.dx, closeTo(focal.dx, 0.5));
    expect(projected.dy, closeTo(focal.dy, 0.5));
    expect(controller.camera.pitch, closeTo(pitchBefore + 0.3, 1e-6));
    expect(controller.camera.is3D, isTrue);
  });

  test('panBy memakai batas pan yang melebar saat zoom tinggi', () {
    final controller = SiteMapController.forTesting(_snapshot());
    controller.updateViewport(const Size(400, 700));
    controller.setZoom(2);
    controller.applyGesture(pan: Offset.zero);

    controller.panBy(const Offset(300, 0));

    expect(controller.camera.panX, closeTo(300, 1e-6));
  });
}
