import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/features/map/data/satellite_tile_loader.dart';
import 'package:secpat_mobile/features/map/domain/map_models.dart';
import 'package:secpat_mobile/features/map/domain/site_layout.dart';
import 'package:secpat_mobile/features/map/presentation/site_map_controller.dart';
import 'package:secpat_mobile/features/map/presentation/site_map_painter.dart';

Future<MapSnapshot> _snapshot() async {
  final raw = await rootBundle.loadString('assets/map/tvri_jateng_site.json');
  return MapSnapshot(layout: SiteLayout.parse(raw));
}

Future<Image> _render(MapSnapshot snapshot, MapCamera camera) async {
  final recorder = PictureRecorder();
  final painter = SiteMapPainter(
    snapshot: snapshot,
    camera: camera,
    palette: MapPalette.fromGlass(GlassColors.dark, isDark: true),
  );
  painter.paint(Canvas(recorder), const Size(360, 780));
  return recorder.endRecording().toImage(360, 780);
}

Future<({int blue, int white, int green, int warmDark, int pixels})> _count(Image image) async {
  final data = await image.toByteData(format: ImageByteFormat.rawRgba);
  final bytes = data!.buffer.asUint8List();
  var blue = 0;
  var white = 0;
  var green = 0;
  var warmDark = 0;
  for (var i = 0; i + 3 < bytes.length; i += 4) {
    final r = bytes[i];
    final g = bytes[i + 1];
    final b = bytes[i + 2];
    if (b > 150 && b > r + 40 && g < 170) blue++;
    if (r > 200 && g > 200 && b > 200) white++;
    if (g > 120 && g > r + 40 && g > b + 20) green++;
    // Atap limasan iconic Studio memakai abu hangat (#57534E/#44403C);
    // atap lama memakai abu biru palette.roof sehingga r < b.
    if (r >= 55 && r <= 115 && r >= b && (r - g).abs() < 12) warmDark++;
  }
  return (blue: blue, white: white, green: green, warmDark: warmDark, pixels: bytes.length ~/ 4);
}

Future<void> _writePng(Image image, String path) async {
  final file = File(path);
  await file.parent.create(recursive: true);
  final data = await image.toByteData(format: ImageByteFormat.png);
  await file.writeAsBytes(data!.buffer.asUint8List());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('auto-fit HP menggambar fasad berwarna, bukan kotak polos', () async {
    final snapshot = await _snapshot();
    final controller = SiteMapController.forTesting(snapshot)
      ..updateViewport(const Size(360, 780));
    final image = await _render(snapshot, controller.camera);
    final counts = await _count(image);
    await _writePng(image, '/tmp/opencode/mobile-map-facades.png');

    expect(counts.blue, greaterThan(150), reason: 'aksen biru TVRI (paritas renderer web)');
    expect(counts.white, greaterThan(1200), reason: 'dinding putih fasad');
  });

  test('zoom GPO menampilkan fasad detail dan papan TVRI', () async {
    final snapshot = await _snapshot();
    const zoom = 2.2;
    final image = await _render(
      snapshot,
      MapCamera(
        yaw: 0.32,
        pitch: 0.92,
        zoom: zoom,
        panX: 168.2 * zoom,
        panY: -100.6 * zoom,
      ),
    );
    final counts = await _count(image);
    await _writePng(image, '/tmp/opencode/mobile-gpo-facade.png');

    expect(counts.blue, greaterThan(750), reason: 'fin dan kanopi GPO (paritas renderer web)');
    expect(counts.white, greaterThan(3500), reason: 'fasad putih GPO');
  });

  test('gedung GOR memakai bahasa desain Studio', () async {
    final snapshot = await _snapshot();
    const zoom = 2.0;
    final image = await _render(
      snapshot,
      MapCamera(
        yaw: 0.32,
        pitch: 0.92,
        zoom: zoom,
        panX: -125.7 * zoom,
        panY: 59.0 * zoom,
      ),
    );
    final counts = await _count(image);
    await _writePng(image, '/tmp/opencode/mobile-gor-facade.png');

    expect(counts.blue, greaterThan(250), reason: 'rusuk biru GOR');
    expect(counts.white, greaterThan(800), reason: 'dinding GOR');
  });

  test('Studio iconic menampilkan rusuk biru eksoskeleton penuh', () async {
    final snapshot = await _snapshot();
    const zoom = 2.0;
    final image = await _render(
      snapshot,
      MapCamera(
        yaw: 0.32,
        pitch: 0.92,
        zoom: zoom,
        panX: 39.0 * zoom,
        panY: -2.6 * zoom,
      ),
    );
    final counts = await _count(image);
    await _writePng(image, '/tmp/opencode/mobile-studio-iconic.png');

    expect(counts.warmDark, greaterThan(6000),
        reason: 'atap limasan abu hangat iconic Studio (renderer web); atap landmark lama abu biru');
    expect(counts.white, greaterThan(800), reason: 'dinding dan neck putih Studio');
  });

  test('parkir dan lapangan digambar hijau solid, bukan abu transparan', () async {
    final snapshot = await _snapshot();
    final controller = SiteMapController.forTesting(snapshot)
      ..updateViewport(const Size(360, 780));
    final image = await _render(snapshot, controller.camera);
    final counts = await _count(image);

    expect(counts.green, greaterThan(300),
        reason: 'permukaan parkir/lapangan hijau solid seperti web');
  });

  test('mode medan memberi tint hijau pada citra satelit', () async {
    final snapshot = await _snapshot();
    final recorder = PictureRecorder();
    Canvas(recorder).drawRect(
      const Rect.fromLTWH(0, 0, 64, 64),
      Paint()..color = const Color(0xFF787878),
    );
    final tileImage = await recorder.endRecording().toImage(64, 64);
    final tile = SatelliteTile(
      topLeft: const Offset(-300, -400),
      topRight: const Offset(300, -400),
      bottomLeft: const Offset(-300, 400),
      image: tileImage,
    );

    Future<int> greenish(bool tint) async {
      final rec = PictureRecorder();
      final painter = SiteMapPainter(
        snapshot: snapshot,
        camera: const MapCamera(yaw: 0, pitch: 1.54, zoom: 0.65, is3D: false),
        palette: MapPalette.fromGlass(GlassColors.dark, isDark: true),
        showDesignOverlay: false,
        satelliteTiles: [tile],
        showSatellite: true,
        terrainTint: tint,
      );
      painter.paint(Canvas(rec), const Size(360, 780));
      final image = await rec.endRecording().toImage(360, 780);
      final data = await image.toByteData(format: ImageByteFormat.rawRgba);
      final bytes = data!.buffer.asUint8List();
      var count = 0;
      for (var i = 0; i + 3 < bytes.length; i += 4) {
        if (bytes[i + 1] > bytes[i] + 5 && bytes[i + 1] > bytes[i + 2] + 20) count++;
      }
      return count;
    }

    expect(await greenish(false), lessThan(1000), reason: 'satelit polos tetap abu');
    expect(await greenish(true), greaterThan(10000), reason: 'tint medan menghijaukan citra');
  });
}
