import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/map/domain/map_models.dart';
import 'package:secpat_mobile/features/map/domain/map_projection.dart';

void main() {
  const size = Size(400, 600);
  const cam = MapCamera(
    yaw: 0,
    pitch: math.pi / 2,
    zoom: 1,
    panX: 0,
    panY: 0,
    is3D: false,
  );

  test('titik nol jatuh di tengah kanvas pada 2D datar', () {
    expect(
      projectPoint(plan: Offset.zero, camera: cam, size: size),
      const Offset(200, 300),
    );
  });

  test('zoom memperbesar jarak dari pusat', () {
    final a = projectPoint(plan: const Offset(10, 0), camera: cam, size: size);
    final b = projectPoint(
      plan: const Offset(10, 0),
      camera: cam.copyWith(zoom: 2),
      size: size,
    );

    expect((b.dx - 200) / (a.dx - 200), closeTo(2, 1e-9));
  });

  test('yaw memutar sumbu x', () {
    final p = projectPoint(
      plan: const Offset(10, 0),
      camera: cam.copyWith(yaw: math.pi / 2),
      size: size,
    );

    expect(p.dx, closeTo(200, 1e-6));
    expect(p.dy, closeTo(310, 1e-6));
  });

  test('tinggi bangunan mengangkat layar pada pandangan miring', () {
    final ground = projectPoint(plan: Offset.zero, camera: mapCamera3D, size: size);
    final top =
        projectPoint(plan: Offset.zero, z: 40, camera: mapCamera3D, size: size);

    expect(top.dy, lessThan(ground.dy - 1));
  });

  test('pada pandangan tegak lurus tinggi tidak menggeser layar', () {
    final ground = projectPoint(plan: Offset.zero, camera: cam, size: size);
    final top = projectPoint(plan: Offset.zero, z: 40, camera: cam, size: size);

    expect(top.dy, closeTo(ground.dy, 1e-9));
  });

  test('pan menggeser seluruh peta', () {
    final p = projectPoint(
      plan: Offset.zero,
      camera: cam.copyWith(panX: 30, panY: -20),
      size: size,
    );

    expect(p, const Offset(230, 280));
  });

  test('clamp membatasi zoom, pitch, dan yaw', () {
    final clamped = clampCamera(
      const MapCamera(yaw: 10, pitch: 3, zoom: 5, panX: 0, panY: 0, is3D: true),
    );

    expect(clamped.zoom, 4.0);
    expect(clamped.pitch, 1.54);
    expect(clamped.yaw, lessThanOrEqualTo(math.pi));
    expect(clamped.yaw, greaterThanOrEqualTo(-math.pi));
  });

  test('clamp menghormati zoom minimum khusus agar zoom out tak keluar', () {
    final clamped = clampCamera(cam.copyWith(zoom: 0.05), minZoom: 0.65);

    expect(clamped.zoom, 0.65);
  });

  test('clamp menjaga pitch minimum agar peta tidak terbalik', () {
    final clamped = clampCamera(cam.copyWith(pitch: 0));

    expect(clamped.pitch, 0.62);
  });

  test('camera 3D dan 2D memakai sudut desain', () {
    expect(mapCamera3D.is3D, isTrue);
    expect(mapCamera3D.pitch, closeTo(0.8, 1e-9));
    expect(mapCamera3D.yaw, closeTo(0.32, 1e-9));
    expect(mapCamera2D.is3D, isFalse);
    expect(mapCamera2D.pitch, closeTo(1.54, 1e-9));
    expect(mapCamera2D.yaw, 0);
  });

  test('hitTest memilih pin terdekat dan memprioritaskan insiden', () {
    const hits = [
      MapHit(
        type: MapMarkerType.checkpoint,
        id: 'c',
        screen: Offset(100, 100),
        radius: 22,
        label: 'C',
      ),
      MapHit(
        type: MapMarkerType.incident,
        id: 'i',
        screen: Offset(104, 100),
        radius: 22,
        label: 'I',
      ),
    ];

    expect(hitTest(hits, const Offset(101, 100))!.id, 'i');
    expect(hitTest(hits, const Offset(300, 300)), isNull);
  });

  test('hitTest memilih yang terjauh di dalam radius bila prioritas sama', () {
    const hits = [
      MapHit(
        type: MapMarkerType.checkpoint,
        id: 'jauh',
        screen: Offset(100, 100),
        radius: 30,
        label: 'A',
      ),
      MapHit(
        type: MapMarkerType.checkpoint,
        id: 'dekat',
        screen: Offset(110, 100),
        radius: 30,
        label: 'B',
      ),
    ];

    expect(hitTest(hits, const Offset(109, 100))!.id, 'dekat');
  });

  test('hitTest mengabaikan pin di luar radius', () {
    const hits = [
      MapHit(
        type: MapMarkerType.checkpoint,
        id: 'c',
        screen: Offset(100, 100),
        radius: 10,
        label: 'C',
      ),
    ];

    expect(hitTest(hits, const Offset(115, 100)), isNull);
  });
}
