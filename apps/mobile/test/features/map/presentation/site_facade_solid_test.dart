import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/features/map/domain/map_models.dart';
import 'package:secpat_mobile/features/map/domain/map_projection.dart';
import 'package:secpat_mobile/features/map/domain/site_layout.dart';
import 'package:secpat_mobile/features/map/presentation/site_facades.dart';
import 'package:secpat_mobile/features/map/presentation/site_map_painter.dart';

Offset _projectLocal(
  SiteBuilding building,
  Offset plan,
  double z, {
  Size size = const Size(420, 420),
  double zoom = 2.4,
}) {
  return projectPoint(
    plan: plan - building.center,
    z: z,
    camera: MapCamera(yaw: 0.32, pitch: 0.92, zoom: zoom, is3D: true),
    size: size,
  );
}

Future<Image> _paintBuilding(
  SiteBuilding building, {
  Size size = const Size(420, 420),
  double zoom = 2.4,
  Color? background,
}) async {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder);
  if (background != null) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
  }
  final camera = MapCamera(yaw: 0.32, pitch: 0.92, zoom: zoom, is3D: true);
  final palette = MapPalette.fromGlass(GlassColors.dark, isDark: true);
  Offset project(Offset plan, double z) => projectPoint(
        plan: plan - building.center,
        z: z,
        camera: camera,
        size: size,
      );
  paintSiteBuilding(
    SiteFacadeContext(
      canvas: canvas,
      size: size,
      project: project,
      depth: (plan) => depthOf(plan: plan - building.center, camera: camera),
      style: FacadeStyle.forMap(
        roof: palette.roof,
        label: palette.label,
        isDark: true,
      ),
      zoom: camera.zoom,
      pitch: camera.pitch,
      overSatellite: false,
    ),
    building,
  );
  return recorder.endRecording().toImage(size.width.toInt(), size.height.toInt());
}

({int r, int g, int b, int a}) _pixelAt(Uint8List bytes, int width, Offset point) {
  final x = point.dx.round().clamp(0, width - 1);
  final y = point.dy.round().clamp(0, width - 1);
  final index = (y * width + x) * 4;
  return (
    r: bytes[index],
    g: bytes[index + 1],
    b: bytes[index + 2],
    a: bytes[index + 3],
  );
}

Future<({int blue, int white, int warmDark})> _count(Image image) async {
  final data = await image.toByteData(format: ImageByteFormat.rawRgba);
  final bytes = data!.buffer.asUint8List();
  var blue = 0;
  var white = 0;
  var warmDark = 0;
  for (var i = 0; i + 3 < bytes.length; i += 4) {
    final r = bytes[i];
    final g = bytes[i + 1];
    final b = bytes[i + 2];
    if (b > 150 && b > r + 40 && g < 170) blue++;
    if (r > 200 && g > 200 && b > 200) white++;
    if (r >= 55 && r <= 115 && r >= b && (r - g).abs() < 12) warmDark++;
  }
  return (blue: blue, white: white, warmDark: warmDark);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<SiteBuilding> loadBuilding(String id) async {
    final raw = await rootBundle.loadString('assets/map/tvri_jateng_site.json');
    return SiteLayout.parse(raw).buildings.firstWhere((b) => b.id == id);
  }

  test('dinding depan dan samping GPO digambar solid, bukan tembus pandang', () async {
    final gpo = await loadBuilding('GPO');
    const size = Size(420, 420);
    const zoom = 2.0;
    final image = await _paintBuilding(gpo, size: size, zoom: zoom);
    final data = await image.toByteData(format: ImageByteFormat.rawRgba);
    final bytes = data!.buffer.asUint8List();

    final southWall = _pixelAt(
      bytes,
      size.width.toInt(),
      _projectLocal(
        gpo,
        Offset(gpo.x, gpo.y + gpo.d / 2),
        5,
        size: size,
        zoom: zoom,
      ),
    );
    expect(southWall.a, 255, reason: 'dinding selatan GPO harus opak dan solid');
    expect(southWall.r, greaterThan(200), reason: 'dinding selatan putih');
    expect(southWall.g, greaterThan(200), reason: 'dinding selatan putih');
    expect(southWall.b, greaterThan(200), reason: 'dinding selatan putih');

    final eastWall = _pixelAt(
      bytes,
      size.width.toInt(),
      _projectLocal(
        gpo,
        Offset(gpo.x + gpo.w / 2, gpo.y + gpo.d * 0.435),
        21,
        size: size,
        zoom: zoom,
      ),
    );
    expect(eastWall.a, 255, reason: 'dinding timur GPO harus opak dan solid');
    expect(eastWall.r, greaterThan(180), reason: 'dinding timur abu terang');
  });

  test('GOR Badminton memakai atap dan rusuk khas Studio Utama', () async {
    final gor = await loadBuilding('BADMINTON');
    final image = await _paintBuilding(
      gor,
      background: const Color(0xFF0B1220),
    );
    final counts = await _count(image);

    expect(counts.warmDark, greaterThan(2000),
        reason: 'atap limasan abu hangat khas Studio Utama, bukan atap hall lama');
    expect(counts.blue, greaterThan(600), reason: 'rusuk biru eksoskeleton Studio');
    expect(counts.white, greaterThan(800), reason: 'dinding dan neck putih Studio');
  });
}
