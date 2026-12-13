import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../domain/site_layout.dart';

/// Projects a plan-space point (optionally at height [z]) to screen pixels.
typedef FacadeProjector = Offset Function(Offset plan, double z);

/// Colors used by facade presets. Kept independent from [MapPalette] so this
/// file stays a pure drawing helper.
class FacadeStyle {
  final Color wallLight;
  final Color wall;
  final Color wallShade;
  final Color roof;
  final Color roofShade;
  final Color accent;
  final Color accentDeep;
  final Color glass;
  final Color glassLit;
  final Color outline;
  final Color label;

  const FacadeStyle({
    required this.wallLight,
    required this.wall,
    required this.wallShade,
    required this.roof,
    required this.roofShade,
    required this.accent,
    required this.accentDeep,
    required this.glass,
    required this.glassLit,
    required this.outline,
    required this.label,
  });

  factory FacadeStyle.forMap({
    required Color roof,
    required Color label,
    required bool isDark,
  }) =>
      FacadeStyle(
        wallLight: isDark ? const Color(0xFFE2E8F0) : const Color(0xFFF8FAFC),
        wall: isDark ? const Color(0xFFCBD5E1) : const Color(0xFFE2E8F0),
        wallShade: isDark ? const Color(0xFF94A3B8) : const Color(0xFFCBD5E1),
        roof: roof,
        roofShade: isDark ? const Color(0xFF1F2937) : const Color(0xFFCBD5E1),
        accent: isDark ? const Color(0xFF3B82F6) : const Color(0xFF1D4ED8),
        accentDeep: isDark ? const Color(0xFF1D4ED8) : const Color(0xFF1E3A8A),
        glass: isDark ? const Color(0xFF0F172A) : const Color(0xFF1E293B),
        glassLit: isDark ? const Color(0xFF334155) : const Color(0xFF475569),
        outline: isDark ? const Color(0x66000000) : const Color(0x33000000),
        label: label,
      );
}

class SiteFacadeContext {
  final Canvas canvas;
  final Size size;
  final FacadeProjector project;
  final double Function(Offset plan) depth;
  final FacadeStyle style;
  final double zoom;
  final bool overSatellite;

  const SiteFacadeContext({
    required this.canvas,
    required this.size,
    required this.project,
    required this.depth,
    required this.style,
    required this.zoom,
    required this.overSatellite,
  });

  bool get showDetail => zoom >= 0.55;
  bool get showFineDetail => zoom >= 0.8;
}

class _Mass {
  final double x;
  final double y;
  final double w;
  final double d;
  final double h;
  final bool isMain;

  const _Mass(this.x, this.y, this.w, this.d, this.h, this.isMain);

  Offset get center => Offset(x, y);
}

/// Draws one building: every mass first, then facade details on visible faces.
void paintSiteBuilding(SiteFacadeContext ctx, SiteBuilding building) {
  if (building.style == 'parking' || building.style == 'court') {
    _paintFlatSlab(ctx, building);
    return;
  }

  final masses = <_Mass>[
    _Mass(building.x, building.y, building.w, building.d, building.h, true),
    for (final part in building.parts)
      _Mass(part.x, part.y, part.w, part.d, part.h, false),
  ]..sort((a, b) => ctx.depth(a.center).compareTo(ctx.depth(b.center)));

  for (final mass in masses) {
    _paintMass(ctx, building, mass);
  }
}

void _paintFlatSlab(SiteFacadeContext ctx, SiteBuilding building) {
  final corners = _corners(building.x, building.y, building.w, building.d);
  final base = corners.map((p) => ctx.project(p, 0)).toList();
  final top = corners.map((p) => ctx.project(p, building.h)).toList();
  ctx.canvas.drawPath(
    Path()..addPolygon(base, true),
    Paint()..color = ctx.style.roofShade.withValues(alpha: 0.5),
  );
  final path = Path()..addPolygon(top, true);
  ctx.canvas.drawPath(
    path,
    Paint()..color = ctx.style.roof.withValues(alpha: 0.92),
  );
  ctx.canvas.drawPath(
    path,
    Paint()
      ..color = ctx.style.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8,
  );
  if (building.style == 'court' && ctx.showDetail) {
    final line = Paint()
      ..color = ctx.style.accent.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    for (final t in const [0.25, 0.5, 0.75]) {
      final a = _lerp(corners[0], corners[1], t);
      final b = _lerp(corners[3], corners[2], t);
      ctx.canvas.drawLine(
        ctx.project(a, building.h),
        ctx.project(b, building.h),
        line,
      );
    }
  }
}

void _paintMass(SiteFacadeContext ctx, SiteBuilding building, _Mass mass) {
  final corners = _corners(mass.x, mass.y, mass.w, mass.d);
  final base = corners.map((p) => ctx.project(p, 0)).toList();

  // Soft ground shadow so the mass sits on the plan or satellite imagery.
  ctx.canvas.drawPath(
    Path()..addPolygon(base, true),
    Paint()
      ..color = (ctx.overSatellite
              ? const Color(0xFF0F172A)
              : ctx.style.outline)
          .withValues(alpha: ctx.overSatellite ? 0.28 : 0.16),
  );

  final faces = _visibleFaces(ctx, mass);
  for (final face in faces) {
    final path = Path()
      ..addPolygon([
        ctx.project(face.a, 0),
        ctx.project(face.b, 0),
        ctx.project(face.b, mass.h),
        ctx.project(face.a, mass.h),
      ], true);
    ctx.canvas.drawPath(path, Paint()..color = face.wallColor);
    ctx.canvas.drawPath(
      path,
      Paint()
        ..color = ctx.style.outline.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7,
    );
  }

  final isGpoWing = building.id == 'GPO' && !mass.isMain;
  if (ctx.showDetail && !isGpoWing) {
    for (final face in faces) {
      _paintFaceDetails(ctx, building, mass, face);
    }
    _paintEntrance(ctx, building, mass);
  }
  if (ctx.showDetail && isGpoWing) {
    _paintGpoWingFacade(ctx, mass);
  }

  final landmark = building.style == 'studio' || building.id == 'BADMINTON';
  if (landmark) {
    _paintLandmarkRoof(ctx, building, mass);
  } else {
    _paintFlatRoof(ctx, mass);
  }

  if (ctx.showDetail && !isGpoWing) {
    _paintSigns(ctx, building, mass);
  }
}

void _paintFlatRoof(SiteFacadeContext ctx, _Mass mass) {
  final corners = _corners(mass.x, mass.y, mass.w, mass.d);
  final top = corners.map((p) => ctx.project(p, mass.h)).toList();
  final path = Path()..addPolygon(top, true);
  ctx.canvas.drawPath(path, Paint()..color = ctx.style.roof);
  ctx.canvas.drawPath(
    path,
    Paint()
      ..color = ctx.style.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9,
  );
  // Parapet highlight along the two viewer-facing edges.
  final parapet = Paint()
    ..color = ctx.style.wallLight
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4;
  ctx.canvas.drawLine(top[3], top[2], parapet);
  ctx.canvas.drawLine(top[2], top[1], parapet);
}

void _paintLandmarkRoof(
  SiteFacadeContext ctx,
  SiteBuilding building,
  _Mass mass,
) {
  final isGor = building.id == 'BADMINTON';
  final baseZ = mass.h;
  final peak = isGor ? 6.0 : 7.0;
  _hipRoof(
    ctx,
    mass.x,
    mass.y,
    mass.w,
    mass.d,
    baseZ,
    peak,
    inset: isGor ? 0.2 : 0.24,
    bottom: ctx.style.roof,
    top: ctx.style.roofShade,
  );

  if (!isGor) {
    final neckW = mass.w * 0.54;
    final neckD = mass.d * 0.54;
    _box(
      ctx,
      mass.x,
      mass.y,
      neckW,
      neckD,
      baseZ + peak,
      baseZ + peak + 6,
      wall: ctx.style.wallLight,
      side: ctx.style.wall,
    );
    if (ctx.showDetail) {
      _blueRibs(ctx, mass.x, mass.y, neckW, neckD, baseZ + peak + 1, baseZ + peak + 5, 5);
    }
    _hipRoof(
      ctx,
      mass.x,
      mass.y,
      neckW,
      neckD,
      baseZ + peak + 6,
      6,
      inset: 0.3,
      bottom: ctx.style.roof,
      top: ctx.style.roofShade,
    );
  }
}

void _hipRoof(
  SiteFacadeContext ctx,
  double x,
  double y,
  double w,
  double d,
  double z0,
  double peak, {
  required double inset,
  required Color bottom,
  required Color top,
}) {
  final lower = _corners(x, y, w, d);
  final upper = _corners(x, y, w * (1 - inset * 2), d * (1 - inset * 2));
  final z1 = z0 + peak;
  for (var i = 0; i < 4; i++) {
    final next = (i + 1) % 4;
    final pts = [
      ctx.project(lower[i], z0),
      ctx.project(lower[next], z0),
      ctx.project(upper[next], z1),
      ctx.project(upper[i], z1),
    ];
    if (_area(pts) >= 0) continue;
    ctx.canvas.drawPath(
      Path()..addPolygon(pts, true),
      Paint()..color = i.isEven ? bottom : top,
    );
  }
  final roof = Path()
    ..addPolygon(upper.map((p) => ctx.project(p, z1)).toList(), true);
  ctx.canvas.drawPath(roof, Paint()..color = top);
  ctx.canvas.drawPath(
    roof,
    Paint()
      ..color = ctx.style.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9,
  );
}

void _box(
  SiteFacadeContext ctx,
  double x,
  double y,
  double w,
  double d,
  double z0,
  double z1, {
  required Color wall,
  required Color side,
}) {
  final corners = _corners(x, y, w, d);
  for (var i = 0; i < 4; i++) {
    final next = (i + 1) % 4;
    final pts = [
      ctx.project(corners[i], z0),
      ctx.project(corners[next], z0),
      ctx.project(corners[next], z1),
      ctx.project(corners[i], z1),
    ];
    if (_area(pts) >= 0) continue;
    ctx.canvas.drawPath(
      Path()..addPolygon(pts, true),
      Paint()..color = i == 0 ? wall : side,
    );
  }
  final top = Path()
    ..addPolygon(
      corners.map((p) => ctx.project(p, z1)).toList(),
      true,
    );
  ctx.canvas.drawPath(top, Paint()..color = wall);
}

void _blueRibs(
  SiteFacadeContext ctx,
  double x,
  double y,
  double w,
  double d,
  double z0,
  double z1,
  int count,
) {
  final south = (Offset(x - w / 2, y + d / 2), Offset(x + w / 2, y + d / 2));
  for (var i = 0; i < count; i++) {
    final t = count == 1 ? 0.5 : (i + 0.5) / count;
    final a = _lerp(south.$1, south.$2, t);
    final b = _lerp(south.$1, south.$2, t + 0.02);
    final pts = [
      ctx.project(a, z0),
      ctx.project(b, z0),
      ctx.project(b, z1),
      ctx.project(a, z1),
    ];
    if (_area(pts) >= 0) continue;
    ctx.canvas.drawPath(
      Path()..addPolygon(pts, true),
      Paint()..color = ctx.style.accent,
    );
  }
}

class _Face {
  final Offset a;
  final Offset b;
  final int index;
  final Color wallColor;

  const _Face(this.a, this.b, this.index, this.wallColor);
}

List<_Face> _visibleFaces(SiteFacadeContext ctx, _Mass mass) {
  final c = _corners(mass.x, mass.y, mass.w, mass.d);
  final edges = <(Offset, Offset)>[
    (c[3], c[2]), // south, brighter
    (c[2], c[1]), // east
    (c[1], c[0]), // north, in shadow
    (c[0], c[3]), // west
  ];
  final result = <_Face>[];
  for (var i = 0; i < edges.length; i++) {
    final (a, b) = edges[i];
    final pts = [
      ctx.project(a, 0),
      ctx.project(b, 0),
      ctx.project(b, mass.h),
      ctx.project(a, mass.h),
    ];
    if (_area(pts) >= -0.01) continue;
    result.add(
      _Face(
        a,
        b,
        i,
        switch (i) {
          0 => ctx.style.wallLight,
          1 => ctx.style.wall,
          3 => ctx.style.wallShade,
          _ => ctx.style.wallShade,
        },
      ),
    );
  }
  return result;
}

void _paintFaceDetails(
  SiteFacadeContext ctx,
  SiteBuilding building,
  _Mass mass,
  _Face face,
) {
  final length = (face.b - face.a).distance;
  if (length < 4) return;

  final style = building.style;
  final isGpo = building.id == 'GPO';
  final isStudio = building.style == 'studio';
  final isGor = building.id == 'BADMINTON';
  final glassColor = face.index == 0 ? ctx.style.glassLit : ctx.style.glass;

  if (style == 'hall' || isGor) {
    final z0 = mass.h * 0.42;
    final z1 = mass.h * 0.78;
    _faceBand(ctx, face, 0.08, 0.92, z0, z1, glassColor);
    if (ctx.showFineDetail && length > 20) {
      final mullions = math.max(3, (length / 8).floor());
      for (var i = 1; i < mullions; i++) {
        _faceLine(
          ctx,
          face,
          i / mullions,
          i / mullions,
          z0,
          z1,
          ctx.style.wallLight.withValues(alpha: 0.8),
          0.8,
        );
      }
    }
  } else if (style == 'guard' || style == 'mushola') {
    _faceBand(ctx, face, 0.18, 0.42, mass.h * 0.3, mass.h * 0.72, glassColor);
    _faceBand(
      ctx,
      face,
      0.58,
      0.74,
      0,
      math.min(10, mass.h * 0.55),
      ctx.style.glass,
    );
  } else {
    // Office / GPO / gudang / kantin: window grid with floor lines.
    final floor = 10.5;
    var z = floor;
    while (z < mass.h - 2) {
      final z0 = z + 2.2;
      final z1 = math.min(z + 7.6, mass.h - 1.2);
      _windowRow(ctx, face, glassColor, z0, z1);
      z += floor;
    }
    if (isGpo) {
      _blueFins(ctx, face, mass);
    }
  }

  // Blue corner pilasters keep the TVRI identity on office masses.
  if (isGpo || isStudio) {
    _faceBand(
      ctx,
      face,
      0.02,
      0.05,
      0,
      mass.h - 0.5,
      ctx.style.accent,
    );
    _faceBand(
      ctx,
      face,
      0.95,
      0.98,
      0,
      mass.h - 0.5,
      ctx.style.accent,
    );
  }

  if (isStudio || isGor) {
    _studioRibs(ctx, face, mass, count: isGor ? 4 : 5);
  }
}

void _windowRow(
  SiteFacadeContext ctx,
  _Face face,
  Color color,
  double z0,
  double z1,
) {
  final length = (face.b - face.a).distance;
  final count = math.min(9, math.max(2, (length / 8).floor()));
  for (var i = 0; i < count; i++) {
    final t0 = 0.06 + (0.88 * i / count) + 0.012;
    final t1 = 0.06 + (0.88 * (i + 1) / count) - 0.012;
    _faceBand(ctx, face, t0, t1, z0, z1, color);
  }
  _faceLine(
    ctx,
    face,
    0.03,
    0.97,
    z0 - 1.4,
    z0 - 1.4,
    ctx.style.wallShade.withValues(alpha: 0.8),
    0.9,
  );
}

void _blueFins(SiteFacadeContext ctx, _Face face, _Mass mass) {
  final length = (face.b - face.a).distance;
  final count = math.max(3, (length / 11).floor());
  for (var i = 0; i <= count; i++) {
    final t = 0.05 + 0.9 * i / count;
    _faceBand(
      ctx,
      face,
      t,
      t + 1.4 / length,
      0,
      mass.h - 1,
      ctx.style.accent,
    );
  }
}

void _studioRibs(
  SiteFacadeContext ctx,
  _Face face,
  _Mass mass, {
  int count = 5,
}) {
  if (face.index != 0) return;
  final length = (face.b - face.a).distance;
  for (var i = 0; i < count; i++) {
    final t = 0.12 + 0.76 * i / (count - 1);
    _faceBand(
      ctx,
      face,
      t,
      t + 1.6 / length,
      0,
      mass.h * 0.62,
      ctx.style.accent,
    );
  }
}

void _paintEntrance(
  SiteFacadeContext ctx,
  SiteBuilding building,
  _Mass mass,
) {
  final style = building.style;
  final needsDoor =
      style == 'office' || style == 'guard' || style == 'mushola' || style == 'hall';
  if (!needsDoor && building.id != 'STUDIO' && building.id != 'GPO') return;

  final frontY = mass.y + mass.d / 2;
  final doorW = math.min(mass.w * 0.38, 22.0);
  final canopyZ = math.min(12.0, mass.h * 0.42);
  final depth = 3.4;

  // Recessed dark entrance.
  final door = [
    ctx.project(Offset(mass.x - doorW / 2, frontY), 0),
    ctx.project(Offset(mass.x + doorW / 2, frontY), 0),
    ctx.project(Offset(mass.x + doorW / 2, frontY), canopyZ - 1),
    ctx.project(Offset(mass.x - doorW / 2, frontY), canopyZ - 1),
  ];
  ctx.canvas.drawPath(
    Path()..addPolygon(door, true),
    Paint()..color = ctx.style.glass,
  );

  // Canopy slab.
  final canopy = [
    ctx.project(Offset(mass.x - doorW / 2 - 2, frontY), canopyZ),
    ctx.project(Offset(mass.x + doorW / 2 + 2, frontY), canopyZ),
    ctx.project(Offset(mass.x + doorW / 2 + 2, frontY + depth), canopyZ),
    ctx.project(Offset(mass.x - doorW / 2 - 2, frontY + depth), canopyZ),
  ];
  ctx.canvas.drawPath(
    Path()..addPolygon(canopy, true),
    Paint()..color = ctx.style.wallLight,
  );
  final fascia = [
    ctx.project(Offset(mass.x - doorW / 2 - 2, frontY + depth), canopyZ),
    ctx.project(Offset(mass.x + doorW / 2 + 2, frontY + depth), canopyZ),
    ctx.project(Offset(mass.x + doorW / 2 + 2, frontY + depth), canopyZ + 1.3),
    ctx.project(Offset(mass.x - doorW / 2 - 2, frontY + depth), canopyZ + 1.3),
  ];
  ctx.canvas.drawPath(
    Path()..addPolygon(fascia, true),
    Paint()..color = ctx.style.accent,
  );

  // Columns.
  for (final side in const [-1, 1]) {
    final cx = mass.x + side * doorW * 0.36;
    final column = [
      ctx.project(Offset(cx - 0.8, frontY + depth - 0.8), 0),
      ctx.project(Offset(cx + 0.8, frontY + depth - 0.8), 0),
      ctx.project(Offset(cx + 0.8, frontY + depth - 0.8), canopyZ),
      ctx.project(Offset(cx - 0.8, frontY + depth - 0.8), canopyZ),
    ];
    ctx.canvas.drawPath(
      Path()..addPolygon(column, true),
      Paint()..color = ctx.style.wallLight,
    );
  }
}

/// GPO entrance portico facing east, matching the user's photo: white columns
/// with blue ornaments, recessed glass, the TVRI sign band, and the second
/// storey window band above the lobby.
void _paintGpoWingFacade(SiteFacadeContext ctx, _Mass mass) {
  final xE = mass.x + mass.w / 2;
  final y0 = mass.y - mass.d / 2;
  final y1 = mass.y + mass.d / 2;
  final h = mass.h;
  final signZ0 = h * 0.46;
  final signZ1 = h * 0.64;
  final east = _Face(
    Offset(xE, y1),
    Offset(xE, y0),
    1,
    ctx.style.wall,
  );

  final south = _Face(
    Offset(mass.x - mass.w / 2, y1),
    Offset(mass.x + mass.w / 2, y1),
    0,
    ctx.style.wallLight,
  );
  _faceBand(ctx, south, 0.08, 0.92, signZ1 + 2, h - 2.2, ctx.style.glassLit);
  if (ctx.showFineDetail) {
    for (var i = 1; i < 3; i++) {
      final t = 0.08 + 0.84 * i / 3;
      _faceLine(
        ctx,
        south,
        t,
        t,
        signZ1 + 2,
        h - 2.2,
        ctx.style.wallLight,
        0.8,
      );
    }
  }
  _faceBand(ctx, east, 0.2, 0.8, 0, signZ0 - 1.6, ctx.style.glass);
  _faceBand(ctx, east, 0.08, 0.92, signZ1 + 2, h - 2.2, ctx.style.glassLit);
  if (ctx.showFineDetail) {
    for (var i = 1; i < 4; i++) {
      final t = 0.08 + 0.84 * i / 4;
      _faceLine(
        ctx,
        east,
        t,
        t,
        signZ1 + 2,
        h - 2.2,
        ctx.style.wallLight,
        0.8,
      );
    }
  }
  // White sign fascia with a blue frame.
  _faceBand(ctx, east, 0.03, 0.97, signZ0, signZ1, ctx.style.wallLight);
  _faceLine(
    ctx,
    east,
    0.03,
    0.97,
    signZ1,
    signZ1,
    ctx.style.accent,
    1.1,
  );
  _faceLine(
    ctx,
    east,
    0.03,
    0.97,
    signZ0,
    signZ0,
    ctx.style.accent,
    0.8,
  );

  // Portico columns on the east face.
  for (final side in const [-1, 1]) {
    final cy = mass.y + side * (mass.d / 2 - 3);
    _box(
      ctx,
      xE + 1.4,
      cy,
      3.0,
      3.2,
      0,
      signZ0 + 0.4,
      wall: ctx.style.wallLight,
      side: ctx.style.wall,
    );
    for (var k = 0; k < 3; k++) {
      final oy = cy + (k - 1) * 0.65;
      final pts = [
        ctx.project(Offset(xE + 2.94, oy - 0.19), 1.2),
        ctx.project(Offset(xE + 2.94, oy + 0.19), 1.2),
        ctx.project(Offset(xE + 2.94, oy + 0.19), signZ0 - 1.4),
        ctx.project(Offset(xE + 2.94, oy - 0.19), signZ0 - 1.4),
      ];
      if (_area(pts) >= 0) continue;
      ctx.canvas.drawPath(
        Path()..addPolygon(pts, true),
        Paint()..color = ctx.style.accent,
      );
    }
  }

  // Drop-off canopy with a blue fascia.
  _box(
    ctx,
    xE + 2.2,
    mass.y,
    4.4,
    mass.d - 2,
    signZ0 - 1.8,
    signZ0 - 0.7,
    wall: ctx.style.wallLight,
    side: ctx.style.wall,
  );
  final fascia = [
    ctx.project(Offset(xE + 4.4, y0 + 0.4), signZ0 - 0.4),
    ctx.project(Offset(xE + 4.4, y1 - 0.4), signZ0 - 0.4),
    ctx.project(Offset(xE + 4.4, y1 - 0.4), signZ1 - 1.2),
    ctx.project(Offset(xE + 4.4, y0 + 0.4), signZ1 - 1.2),
  ];
  if (_area(fascia) < 0) {
    ctx.canvas.drawPath(
      Path()..addPolygon(fascia, true),
      Paint()..color = ctx.style.accent,
    );
  }

  // Sign lettering sits on the east fascia plane.
  _centeredText(
    ctx,
    'TVRI',
    ctx.project(Offset(xE + 0.3, mass.y - 1.6), (signZ0 + signZ1) / 2 + 0.2),
    ctx.style.accentDeep,
    math.max(4, 2.4 * ctx.zoom),
  );
  if (ctx.showFineDetail) {
    _centeredText(
      ctx,
      'JAWA TENGAH',
      ctx.project(Offset(xE + 0.3, mass.y - 1.6), signZ0 + 1.2),
      ctx.style.accent,
      math.max(3, 1.1 * ctx.zoom),
    );
  }
}

void _paintSigns(
  SiteFacadeContext ctx,
  SiteBuilding building,
  _Mass mass,
) {
  if (building.id == 'STUDIO') {
    if (!mass.isMain && ctx.showFineDetail) {
      final frontY = mass.y + mass.d / 2;
      _board(ctx, mass.x, frontY, 16, mass.h - 5, mass.h - 0.6, 'TVRI');
      _pediment(ctx, mass);
    }
    return;
  }
  if (building.id == 'GPO') {
    if (mass.isMain) {
      _board(ctx, mass.x, mass.y + mass.d / 2, 18, mass.h - 4, mass.h - 1, 'TVRI');
    }
    return;
  }
  if (building.id == 'BADMINTON') {
    final frontY = mass.y + mass.d / 2;
    _board(ctx, mass.x, frontY, 18, mass.h - 4, mass.h - 1, 'GOR');
  }
}

void _board(
  SiteFacadeContext ctx,
  double x,
  double frontY,
  double width,
  double z0,
  double z1,
  String text,
) {
  final pts = [
    ctx.project(Offset(x - width / 2, frontY), z0),
    ctx.project(Offset(x + width / 2, frontY), z0),
    ctx.project(Offset(x + width / 2, frontY), z1),
    ctx.project(Offset(x - width / 2, frontY), z1),
  ];
  if (_area(pts) >= 0) return;
  ctx.canvas.drawPath(
    Path()..addPolygon(pts, true),
    Paint()..color = ctx.style.wallLight,
  );
  if (!ctx.showFineDetail) return;
  _centeredText(
    ctx,
    text,
    ctx.project(Offset(x, frontY), (z0 + z1) / 2),
    ctx.style.accentDeep,
    math.max(6, 3.1 * ctx.zoom),
  );
}

void _pediment(SiteFacadeContext ctx, _Mass wing) {
  final frontY = wing.y + wing.d / 2;
  final baseZ = wing.h;
  final half = wing.w * 0.34;
  final blue = [
    ctx.project(Offset(wing.x - half - 1, frontY - 0.4), baseZ - 0.6),
    ctx.project(Offset(wing.x + half + 1, frontY - 0.4), baseZ - 0.6),
    ctx.project(Offset(wing.x, frontY - 0.4), baseZ + 9),
  ];
  if (_area(blue) >= 0) return;
  ctx.canvas.drawPath(
    Path()..addPolygon(blue, true),
    Paint()..color = ctx.style.accent,
  );
  final inner = [
    ctx.project(Offset(wing.x - half + 3, frontY - 0.3), baseZ - 0.1),
    ctx.project(Offset(wing.x + half - 3, frontY - 0.3), baseZ - 0.1),
    ctx.project(Offset(wing.x, frontY - 0.3), baseZ + 6.4),
  ];
  ctx.canvas.drawPath(
    Path()..addPolygon(inner, true),
    Paint()..color = ctx.style.wallLight,
  );
  if (ctx.showFineDetail) {
    _centeredText(
      ctx,
      'TVRI',
      ctx.project(Offset(wing.x, frontY - 0.2), baseZ + 2.6),
      ctx.style.accentDeep,
      math.max(6, 3.0 * ctx.zoom),
    );
  }
}

void _centeredText(
  SiteFacadeContext ctx,
  String text,
  Offset anchor,
  Color color,
  double fontSize,
) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.4,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  painter.paint(
    ctx.canvas,
    anchor.translate(-painter.width / 2, -painter.height / 2),
  );
}

void _faceBand(
  SiteFacadeContext ctx,
  _Face face,
  double t0,
  double t1,
  double z0,
  double z1,
  Color color,
) {
  final a0 = _lerp(face.a, face.b, t0);
  final a1 = _lerp(face.a, face.b, t1);
  final pts = [
    ctx.project(a0, z0),
    ctx.project(a1, z0),
    ctx.project(a1, z1),
    ctx.project(a0, z1),
  ];
  if (_area(pts) >= -0.01) return;
  ctx.canvas.drawPath(
    Path()..addPolygon(pts, true),
    Paint()..color = color,
  );
}

void _faceLine(
  SiteFacadeContext ctx,
  _Face face,
  double t0,
  double t1,
  double z0,
  double z1,
  Color color,
  double width,
) {
  ctx.canvas.drawLine(
    ctx.project(_lerp(face.a, face.b, t0), z0),
    ctx.project(_lerp(face.a, face.b, t1), z1),
    Paint()
      ..color = color
      ..strokeWidth = width,
  );
}

List<Offset> _corners(double x, double y, double w, double d) => [
      Offset(x - w / 2, y - d / 2), // NW
      Offset(x + w / 2, y - d / 2), // NE
      Offset(x + w / 2, y + d / 2), // SE
      Offset(x - w / 2, y + d / 2), // SW
    ];

Offset _lerp(Offset a, Offset b, double t) =>
    Offset(a.dx + (b.dx - a.dx) * t, a.dy + (b.dy - a.dy) * t);

double _area(List<Offset> points) {
  var sum = 0.0;
  for (var i = 0; i < points.length; i++) {
    final a = points[i];
    final b = points[(i + 1) % points.length];
    sum += a.dx * b.dy - b.dx * a.dy;
  }
  return sum / 2;
}
