import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/features/map/domain/map_models.dart';
import 'package:secpat_mobile/features/map/domain/site_layout.dart';
import 'package:secpat_mobile/features/map/presentation/site_map_painter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('palette bernilai sama tidak memicu repaint, kamera berubah tetap repaint', () async {
    final raw = await rootBundle.loadString('assets/map/tvri_jateng_site.json');
    final snapshot = MapSnapshot(layout: SiteLayout.parse(raw));
    const camera = MapCamera(yaw: 0.32, pitch: 0.8, zoom: 1, is3D: true);

    SiteMapPainter make(MapCamera cam) => SiteMapPainter(
          snapshot: snapshot,
          camera: cam,
          palette: MapPalette.fromGlass(GlassColors.dark, isDark: true),
        );

    final painter = make(camera);

    expect(
      make(camera).shouldRepaint(painter),
      isFalse,
      reason: 'instance palette baru dari fromGlass yang sama harus dianggap sama',
    );
    expect(make(camera.copyWith(panX: 10)).shouldRepaint(painter), isTrue);
  });
}
