import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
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

Future<({int blue, int white, int pixels})> _count(Image image) async {
  final data = await image.toByteData(format: ImageByteFormat.rawRgba);
  final bytes = data!.buffer.asUint8List();
  var blue = 0;
  var white = 0;
  for (var i = 0; i + 3 < bytes.length; i += 4) {
    final r = bytes[i];
    final g = bytes[i + 1];
    final b = bytes[i + 2];
    if (b > 150 && b > r + 40 && g < 170) blue++;
    if (r > 200 && g > 200 && b > 200) white++;
  }
  return (blue: blue, white: white, pixels: bytes.length ~/ 4);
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

    expect(counts.blue, greaterThan(300), reason: 'aksen biru TVRI');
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

    expect(counts.blue, greaterThan(900), reason: 'fin dan kanopi GPO');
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
}
