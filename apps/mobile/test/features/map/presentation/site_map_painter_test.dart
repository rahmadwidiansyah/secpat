import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/features/map/domain/map_models.dart';
import 'package:secpat_mobile/features/map/domain/map_projection.dart';
import 'package:secpat_mobile/features/map/domain/site_layout.dart';
import 'package:secpat_mobile/features/map/presentation/site_map_painter.dart';

MapSnapshot _snapshot() => const MapSnapshot(
      layout: SiteLayout(
        id: 'test',
        title: 'Test',
        subtitle: '',
        bounds: PlanBounds(minX: -200, minY: -200, maxX: 200, maxY: 200),
        buildings: [
          SiteBuilding(
            id: 'STUDIO',
            name: 'Gedung Studio Utama',
            x: 0,
            y: 0,
            w: 100,
            d: 100,
            h: 40,
            style: 'studio',
            aliases: ['studio'],
          ),
        ],
        tower: SiteTower(x: -60, y: 40, h: 96, name: 'Tower'),
        flag: Offset(-35, 60),
      ),
      placements: [
        MapPlacement(
          type: MapMarkerType.checkpoint,
          id: 'c1',
          code: 'CP-POS-UTAMA',
          label: 'CP-POS-UTAMA · Pos Satpam',
          plan: Offset(10, 20),
          source: PlacementSource.anchor,
          isNext: true,
        ),
        MapPlacement(
          type: MapMarkerType.incident,
          id: 'i1',
          label: 'Lampu mati',
          plan: Offset(5, 5),
          source: PlacementSource.approximate,
          isUrgent: true,
        ),
      ],
      totalCheckpoints: 4,
      hasActiveRound: true,
    );

MapPalette _palette() => MapPalette.fromGlass(GlassColors.dark, isDark: true);

void main() {
  test('painter mengumpulkan satu hit per marker yang tergambar', () {
    final painter = SiteMapPainter(
      snapshot: _snapshot(),
      camera: mapCamera3D,
      palette: _palette(),
    );

    painter.paint(Canvas(PictureRecorder()), const Size(400, 700));

    expect(
      painter.hits.where((h) => h.type != MapMarkerType.building).length,
      _snapshot().placements.length,
    );
    for (final hit in painter.hits) {
      expect(hit.screen.dx, inInclusiveRange(-80, 480));
      expect(hit.screen.dy, inInclusiveRange(-80, 780));
      expect(hit.radius, greaterThanOrEqualTo(22));
    }
  });

  test('shouldRepaint hanya saat kamera, snapshot, atau palet berubah', () {
    final a = SiteMapPainter(
      snapshot: _snapshot(),
      camera: mapCamera3D,
      palette: _palette(),
    );
    final b = SiteMapPainter(
      snapshot: _snapshot(),
      camera: mapCamera3D,
      palette: _palette(),
    );
    expect(a.shouldRepaint(b), isFalse);

    final c = SiteMapPainter(
      snapshot: _snapshot(),
      camera: mapCamera3D.copyWith(zoom: 1.2),
      palette: _palette(),
    );
    expect(a.shouldRepaint(c), isTrue);
  });

  test('setiap marker punya label semantik', () {
    final painter = SiteMapPainter(
      snapshot: _snapshot(),
      camera: mapCamera3D,
      palette: _palette(),
    );
    painter.paint(Canvas(PictureRecorder()), const Size(400, 700));

    final semantics = painter.semanticsBuilder(const Size(400, 700));

    expect(semantics.length, _snapshot().placements.length);
    expect(semantics.first.properties.label, contains('CP-'));
  });

  test('painter tidak melempar pada kamera ekstrem atau kanvas kecil', () {
    for (final camera in [
      mapCamera2D.copyWith(zoom: 0.65, yaw: 3.1),
      mapCamera3D.copyWith(zoom: 1.85, pitch: 0.35),
      mapCamera3D.copyWith(panX: 5000, panY: -5000),
    ]) {
      final painter = SiteMapPainter(
        snapshot: _snapshot(),
        camera: camera,
        palette: _palette(),
      );
      painter.paint(Canvas(PictureRecorder()), const Size(120, 180));
    }
  });

  test('perubahan posisi penjaga memicu repaint', () {
    final a = SiteMapPainter(
      snapshot: _snapshot(),
      camera: mapCamera3D,
      palette: _palette(),
    );
    final b = SiteMapPainter(
      snapshot: _snapshot(),
      camera: mapCamera3D,
      palette: _palette(),
      guardPlan: const Offset(10, 10),
    );

    expect(a.shouldRepaint(b), isTrue);
    b.paint(Canvas(PictureRecorder()), const Size(400, 700));
  });

  test('palet gelap dan terang berbeda', () {
    final dark = MapPalette.fromGlass(GlassColors.dark, isDark: true);
    final light = MapPalette.fromGlass(GlassColors.light, isDark: false);

    expect(dark.roof, isNot(light.roof));
    expect(dark.label, GlassColors.dark.textPrimary);
    expect(light.label, GlassColors.light.textPrimary);
  });
}
