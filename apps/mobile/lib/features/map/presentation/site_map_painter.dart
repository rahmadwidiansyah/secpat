import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/satellite_tile_loader.dart';
import 'package:flutter/semantics.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/map_models.dart';
import '../domain/map_projection.dart';
import '../domain/site_layout.dart';
import 'site_facades.dart';

/// Colors for one map frame. Kept separate from [GlassColors] so the painter
/// stays usable without a widget tree (and without a theme rebuild).
class MapPalette {
  final Color background;
  final Color grid;
  final Color plaza;
  final Color road;
  final Color roadEdge;
  final Color roadLine;
  final Color wall;
  final Color roof;
  final Color roofAccent;
  final Color label;
  final Color labelMuted;
  final Color checkpointDone;
  final Color checkpointNext;
  final Color checkpointPending;
  final Color incidentUrgent;
  final Color incidentOpen;
  final Color guard;
  final Color ring;

  const MapPalette({
    required this.background,
    required this.grid,
    required this.plaza,
    required this.road,
    required this.roadEdge,
    required this.roadLine,
    required this.wall,
    required this.roof,
    required this.roofAccent,
    required this.label,
    required this.labelMuted,
    required this.checkpointDone,
    required this.checkpointNext,
    required this.checkpointPending,
    required this.incidentUrgent,
    required this.incidentOpen,
    required this.guard,
    required this.ring,
  });

  factory MapPalette.fromGlass(GlassColors glass, {required bool isDark}) =>
      MapPalette(
        background: glass.canvas,
        grid: glass.border,
        plaza: isDark ? const Color(0xFF151B27) : const Color(0xFFE7EDF5),
        road: isDark ? const Color(0xFF26303F) : const Color(0xFFC6D0DE),
        roadEdge: isDark ? const Color(0xFF3D4A5F) : const Color(0xFF94A3B8),
        roadLine: isDark ? const Color(0xFF9AA7BB) : const Color(0xFF64748B),
        wall: isDark ? const Color(0xFF1E2636) : const Color(0xFFD7DEE9),
        roof: isDark ? const Color(0xFF3B4960) : const Color(0xFFBDC9DA),
        roofAccent: glass.accentBorder,
        label: glass.textPrimary,
        labelMuted: glass.textMuted,
        checkpointDone: glass.success,
        checkpointNext: glass.accentText,
        checkpointPending: glass.textSecondary,
        incidentUrgent: glass.danger,
        incidentOpen: glass.warning,
        guard: glass.accent,
        ring: glass.accentSoft,
      );

  @override
  bool operator ==(Object other) =>
      other is MapPalette &&
      other.background == background &&
      other.grid == grid &&
      other.plaza == plaza &&
      other.road == road &&
      other.roadEdge == roadEdge &&
      other.roadLine == roadLine &&
      other.wall == wall &&
      other.roof == roof &&
      other.roofAccent == roofAccent &&
      other.label == label &&
      other.labelMuted == labelMuted &&
      other.checkpointDone == checkpointDone &&
      other.checkpointNext == checkpointNext &&
      other.checkpointPending == checkpointPending &&
      other.incidentUrgent == incidentUrgent &&
      other.incidentOpen == incidentOpen &&
      other.guard == guard &&
      other.ring == ring;

  @override
  int get hashCode => Object.hashAll([
        background,
        grid,
        plaza,
        road,
        roadEdge,
        roadLine,
        wall,
        roof,
        roofAccent,
        label,
        labelMuted,
        checkpointDone,
        checkpointNext,
        checkpointPending,
        incidentUrgent,
        incidentOpen,
        guard,
        ring,
      ]);
}

/// Draws the isometric compound: ground, plaza, roads, extruded buildings,
/// tower, flag, then checkpoint and incident pins. Every pin it draws is also
/// recorded in [hits] so taps can be resolved without repainting.
/// Urutan gambar bangunan: permukaan datar (parkir, lapangan) lebih dulu,
/// lalu bangunan bertingkat dari belakang ke depan. Tanpa pemisahan ini, area
/// parkir yang dekat kamera menimpa atap bangunan di belakangnya sehingga
/// terlihat tembus pandang.
List<SiteBuilding> paintingOrder(List<SiteBuilding> buildings, MapCamera camera) {
  final ordered = [...buildings]..sort(
      (a, b) => depthOf(plan: a.center, camera: camera)
          .compareTo(depthOf(plan: b.center, camera: camera)),
    );
  bool flat(SiteBuilding b) => b.style == 'parking' || b.style == 'court';
  return [
    ...ordered.where(flat),
    ...ordered.where((b) => !flat(b)),
  ];
}

class SiteMapPainter extends CustomPainter {
  SiteMapPainter({
    required this.snapshot,
    required this.camera,
    required this.palette,
    this.showLabels = true,
    this.showDesignOverlay = true,
    this.showMarkers = true,
    this.guardPlan,
    this.satelliteTiles = const [],
    this.showSatellite = false,
    this.terrainTint = false,
    this.satelliteAttribution = '',
  });

  final MapSnapshot snapshot;
  final MapCamera camera;
  final MapPalette palette;
  final bool showLabels;
  final bool showDesignOverlay;
  final bool showMarkers;

  /// Decoded imagery tiles (plan-space rects) drawn under the schematic layers.
  final List<SatelliteTile> satelliteTiles;
  final bool showSatellite;
  final bool terrainTint;
  final String satelliteAttribution;

  /// Guard position in plan units, or null when GPS is unavailable.
  final Offset? guardPlan;

  final List<MapHit> hits = [];

  // Layout teks mahal per frame; kunci hanya bergantung teks/ukuran/warna yang
  // konstan selama rotasi sehingga cache ini memangkas biaya utama repaint.
  static final Map<String, TextPainter> _textCache = {};

  Offset _project(Offset plan, {double z = 0, required Size size}) =>
      projectPoint(plan: plan, z: z, camera: camera, size: size);

  @override
  void paint(Canvas canvas, Size size) {
    hits.clear();

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = palette.background,
    );

    final satellite = showSatellite && satelliteTiles.isNotEmpty;
    if (satellite) {
      _paintSatellite(canvas, size);
    } else {
      _paintGrid(canvas, size);
      _paintPolygons(canvas, size, snapshot.layout.plazas, palette.plaza);
    }
    // Skema tetap digambar di atas citra kecuali pengguna menyembunyikannya;
    // jika citra gagal dimuat, skema selalu tampil agar peta tidak kosong.
    final designVisible = !satellite || showDesignOverlay;
    if (designVisible) {
      _paintRoads(canvas, size);
      _paintBuildings(canvas, size);
      _paintTower(canvas, size);
      _paintFlag(canvas, size);
    }
    if (showMarkers) {
      _paintPlacements(canvas, size);
    }
    _paintGuard(canvas, size);
    if (satellite && satelliteAttribution.isNotEmpty) {
      _paintText(
        canvas,
        satelliteAttribution,
        Offset(12, size.height - 18),
        palette.labelMuted,
        fontSize: 8.5,
        maxWidth: 240,
      );
    }
  }

  /// Draws the cached tiles through the same camera projection as the plan.
  ///
  /// Each tile is a parallelogram in plan space, so it gets its own affine
  /// matrix built from its three projected corners. This keeps imagery glued
  /// to the ground under pan, zoom, yaw, and tilt without needing a map SDK.
  void _paintSatellite(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFFFFFFF);
    if (terrainTint) {
      // Tint medan: desaturasi ke arah hijau-coklat khas peta medan.
      paint.colorFilter = const ColorFilter.matrix(<double>[
        0.45, 0.25, 0.05, 0, 18,
        0.25, 0.45, 0.08, 0, 22,
        0.05, 0.18, 0.12, 0, 6,
        0, 0, 0, 1, 0,
      ]);
    }
    for (final tile in satelliteTiles) {
      final tl = _project(tile.topLeft, size: size);
      final tr = _project(tile.topRight, size: size);
      final bl = _project(tile.bottomLeft, size: size);

      // Cull tiles whose on-screen bounds miss the viewport entirely.
      final tileBounds = Rect.fromPoints(tl, tr).expandToInclude(
        Rect.fromPoints(bl, bl + (tr - tl)),
      );
      if (!tileBounds.overlaps(Offset.zero & size)) continue;

      final image = tile.image;
      canvas.save();
      canvas.transform(
        Float64List.fromList([
          tr.dx - tl.dx, tr.dy - tl.dy, 0, 0,
          bl.dx - tl.dx, bl.dy - tl.dy, 0, 0,
          0, 0, 1, 0,
          tl.dx, tl.dy, 0, 1,
        ]),
      );
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        const Rect.fromLTWH(0, 0, 1, 1),
        paint,
      );
      canvas.restore();
    }
  }

  void _paintGuard(Canvas canvas, Size size) {
    final plan = guardPlan;
    if (plan == null) return;

    final screen = _project(plan, size: size);
    canvas.drawCircle(
      screen,
      16 * camera.zoom,
      Paint()..color = palette.ring,
    );
    canvas.drawCircle(
      screen,
      6 * camera.zoom,
      Paint()..color = palette.guard,
    );
    canvas.drawCircle(
      screen,
      11 * camera.zoom,
      Paint()
        ..color = palette.guard
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  void _paintGrid(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = palette.grid
      ..strokeWidth = 1;
    const step = 60.0;
    for (var x = -300.0; x <= 300.0; x += step) {
      canvas.drawLine(
        _project(Offset(x, -320), size: size),
        _project(Offset(x, 320), size: size),
        paint,
      );
    }
    for (var y = -320.0; y <= 320.0; y += step) {
      canvas.drawLine(
        _project(Offset(-300, y), size: size),
        _project(Offset(300, y), size: size),
        paint,
      );
    }
  }

  void _paintPolygons(
    Canvas canvas,
    Size size,
    List<List<Offset>> polygons,
    Color color,
  ) {
    final paint = Paint()..color = color;
    for (final polygon in polygons) {
      if (polygon.length < 3) continue;
      final path = Path()
        ..addPolygon(
          [for (final point in polygon) _project(point, size: size)],
          true,
        );
      canvas.drawPath(path, paint);
    }
  }

  void _paintRoads(Canvas canvas, Size size) {
    final edge = Paint()
      ..color = palette.roadEdge
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18 * camera.zoom
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = palette.road
      ..style = PaintingStyle.stroke
      ..strokeWidth = 13 * camera.zoom
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final line = Paint()
      ..color = palette.roadLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    final paths = [
      for (final road in snapshot.layout.roads)
        if (road.length >= 2)
          Path()..addPolygon([for (final point in road) _project(point, size: size)], false),
    ];
    for (final path in paths) {
      canvas.drawPath(path, edge);
    }
    for (final path in paths) {
      canvas.drawPath(path, fill);
    }
    for (final path in paths) {
      canvas.drawPath(path, line);
    }
  }

  void _paintBuildings(Canvas canvas, Size size) {
    for (final building in paintingOrder(snapshot.layout.buildings, camera)) {
      _paintBuilding(canvas, size, building);
    }
  }

  void _paintBuilding(Canvas canvas, Size size, SiteBuilding building) {
    final isDark = palette.background.computeLuminance() < 0.5;
    paintSiteBuilding(
      SiteFacadeContext(
        canvas: canvas,
        size: size,
        project: (plan, z) => _project(plan, z: z, size: size),
        depth: (plan) => depthOf(plan: plan, camera: camera),
        style: FacadeStyle.forMap(
          roof: palette.roof,
          label: palette.label,
          isDark: isDark,
        ),
        zoom: camera.zoom,
        pitch: camera.pitch,
        overSatellite: showSatellite && satelliteTiles.isNotEmpty,
      ),
      building,
    );

    hits.add(
      MapHit(
        type: MapMarkerType.building,
        id: building.id,
        screen: _project(building.center, z: building.h / 2, size: size),
        radius: math.max(22, math.min(building.w, building.d) * camera.zoom * 0.5),
        label: building.name,
      ),
    );
    if (!showLabels || camera.zoom < 0.5) {
      return;
    }

    _paintText(
      canvas,
      building.style == 'parking' ? 'P' : building.name,
      _project(building.center, z: building.h + 6, size: size),
      palette.label,
      fontSize: 10,
      maxWidth: 130,
    );
  }

  void _paintTower(Canvas canvas, Size size) {
    final tower = snapshot.layout.tower;
    if (tower == null) return;

    final center = Offset(tower.x, tower.y);
    final top = _project(center, z: tower.h, size: size);
    final base = _project(center, size: size);

    canvas.drawLine(
      base,
      top,
      Paint()
        ..color = palette.roofAccent
        ..strokeWidth = math.max(2.0, 3 * camera.zoom)
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      top,
      math.max(2.0, 3.5 * camera.zoom),
      Paint()..color = palette.incidentUrgent,
    );

    if (showLabels && camera.zoom >= 0.5) {
      _paintText(
        canvas,
        tower.name,
        top.translate(0, -12),
        palette.labelMuted,
        fontSize: 9,
        maxWidth: 110,
      );
    }
  }

  void _paintFlag(Canvas canvas, Size size) {
    final flag = snapshot.layout.flag;
    if (flag == null) return;

    final base = _project(flag, size: size);
    final top = _project(flag, z: 22, size: size);
    final pole = Paint()
      ..color = palette.labelMuted
      ..strokeWidth = math.max(1.0, 1.5 * camera.zoom);
    canvas.drawLine(base, top, pole);
    canvas.drawPath(
      Path()
        ..addPolygon(
          [top, top.translate(10 * camera.zoom, 3 * camera.zoom), top.translate(0, 7 * camera.zoom)],
          true,
        ),
      Paint()..color = palette.incidentUrgent,
    );
  }

  void _paintPlacements(Canvas canvas, Size size) {
    final ordered = [...snapshot.placements]
      ..sort((a, b) => depthOf(plan: a.plan, camera: camera)
          .compareTo(depthOf(plan: b.plan, camera: camera)));

    for (final placement in ordered) {
      final screen = _project(placement.plan, size: size);
      if (placement.type == MapMarkerType.incident) {
        _paintIncident(canvas, size, placement, screen);
      } else {
        _paintCheckpoint(canvas, size, placement, screen);
      }
    }
  }

  void _paintCheckpoint(
    Canvas canvas,
    Size size,
    MapPlacement placement,
    Offset screen,
  ) {
    final color = placement.isDone
        ? palette.checkpointDone
        : placement.isNext
            ? palette.checkpointNext
            : palette.checkpointPending;

    if (placement.isNext) {
      canvas.drawCircle(
        screen,
        18 * camera.zoom,
        Paint()
          ..color = palette.ring
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        screen,
        18 * camera.zoom,
        Paint()
          ..color = palette.checkpointNext
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    canvas.drawCircle(
      screen,
      10 * camera.zoom,
      Paint()..color = palette.background.withValues(alpha: 0.85),
    );
    canvas.drawCircle(
      screen,
      8 * camera.zoom,
      Paint()..color = color,
    );
    if (placement.isDone) {
      canvas.drawCircle(
        screen,
        4 * camera.zoom,
        Paint()..color = palette.background,
      );
    }

    hits.add(
      MapHit(
        type: MapMarkerType.checkpoint,
        id: placement.id,
        screen: screen,
        radius: 22,
        label: placement.label,
      ),
    );

    if (showLabels && camera.zoom >= 0.5) {
      _paintText(
        canvas,
        placement.order == null ? placement.code : '${placement.order}',
        screen.translate(0, -14 * camera.zoom),
        palette.label,
        fontSize: 9,
        maxWidth: 40,
        centered: true,
      );
    }
  }

  void _paintIncident(
    Canvas canvas,
    Size size,
    MapPlacement placement,
    Offset screen,
  ) {
    final color =
        placement.isUrgent ? palette.incidentUrgent : palette.incidentOpen;
    final radius = 9 * camera.zoom;
    final path = Path()
      ..addPolygon(
        [
          screen.translate(0, -radius),
          screen.translate(radius, 0),
          screen.translate(0, radius),
          screen.translate(-radius, 0),
        ],
        true,
      );
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = palette.background
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    hits.add(
      MapHit(
        type: MapMarkerType.incident,
        id: placement.id,
        screen: screen,
        radius: 22,
        label: placement.label,
      ),
    );

    if (showLabels && camera.zoom >= 0.5) {
      _paintText(
        canvas,
        placement.label,
        screen.translate(0, radius + 4),
        palette.label,
        fontSize: 9,
        maxWidth: 120,
        centered: true,
      );
    }
  }

  void _paintText(
    Canvas canvas,
    String text,
    Offset anchor,
    Color color, {
    required double fontSize,
    required double maxWidth,
    bool centered = false,
  }) {
    if (text.isEmpty) return;
    final cacheKey = '$text|$fontSize|$maxWidth|$centered|${color.toARGB32()}';
    var painter = _textCache[cacheKey];
    if (painter == null) {
      if (_textCache.length > 300) _textCache.clear();
      painter = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: color,
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
          ),
        ),
        textAlign: centered ? TextAlign.center : TextAlign.left,
        textDirection: TextDirection.ltr,
        maxLines: 2,
        ellipsis: '…',
      )..layout(maxWidth: maxWidth);
      _textCache[cacheKey] = painter;
    }

    final offset = centered
        ? anchor.translate(-painter.width / 2, -painter.height / 2)
        : anchor;
    painter.paint(canvas, offset);
  }

  @override
  SemanticsBuilderCallback get semanticsBuilder => (Size size) {
        final descriptions = <CustomPainterSemantics>[];
        for (final placement in snapshot.placements) {
          final screen = projectPoint(
            plan: placement.plan,
            camera: camera,
            size: size,
          );
          descriptions.add(
            CustomPainterSemantics(
              rect: Rect.fromCircle(center: screen, radius: 24),
              properties: SemanticsProperties(
                label: placement.label,
                textDirection: TextDirection.ltr,
                button: true,
              ),
            ),
          );
        }
        return descriptions;
      };

  @override
  bool shouldRepaint(covariant SiteMapPainter oldDelegate) =>
      oldDelegate.snapshot != snapshot ||
      oldDelegate.camera != camera ||
      oldDelegate.palette != palette ||
      oldDelegate.showLabels != showLabels ||
      oldDelegate.showDesignOverlay != showDesignOverlay ||
      oldDelegate.showMarkers != showMarkers ||
      oldDelegate.guardPlan != guardPlan ||
      oldDelegate.showSatellite != showSatellite ||
      oldDelegate.satelliteTiles != satelliteTiles;
}
