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
  final Color green;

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
    required this.green,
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
        green: const Color(0xFF22C55E),
      );
}

class SiteFacadeContext {
  final Canvas canvas;
  final Size size;
  final FacadeProjector project;
  final double Function(Offset plan) depth;
  final FacadeStyle style;
  final double zoom;
  final double pitch;
  final bool overSatellite;

  const SiteFacadeContext({
    required this.canvas,
    required this.size,
    required this.project,
    required this.depth,
    required this.style,
    required this.zoom,
    required this.pitch,
    required this.overSatellite,
  });

  bool get showDetail => zoom >= 0.3;
  bool get showFineDetail => zoom >= 0.5;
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

  final view = building.rotation == 0
      ? ctx
      : _rotatedContext(ctx, building.center, building.rotation);
  for (final mass in masses) {
    _paintMass(view, building, mass);
  }
}

/// Wraps the projector so one building's geometry is rotated around its center.
SiteFacadeContext _rotatedContext(
  SiteFacadeContext ctx,
  Offset center,
  double angle,
) {
  final cos = math.cos(angle), sin = math.sin(angle);
  Offset project(Offset plan, double z) {
    final dx = plan.dx - center.dx, dy = plan.dy - center.dy;
    return ctx.project(
      Offset(center.dx + dx * cos - dy * sin, center.dy + dx * sin + dy * cos),
      z,
    );
  }

  return SiteFacadeContext(
    canvas: ctx.canvas,
    size: ctx.size,
    project: project,
    depth: ctx.depth,
    style: ctx.style,
    zoom: ctx.zoom,
    pitch: ctx.pitch,
    overSatellite: ctx.overSatellite,
  );
}

void _paintFlatSlab(SiteFacadeContext ctx, SiteBuilding building) {
  final corners = _corners(building.x, building.y, building.w, building.d);
  final base = corners.map((p) => ctx.project(p, 0)).toList();
  final top = corners.map((p) => ctx.project(p, building.h)).toList();
  ctx.canvas.drawPath(
    Path()..addPolygon(base, true),
    Paint()..color = ctx.style.wall,
  );
  for (var i = 0; i < 4; i++) {
    final next = (i + 1) % 4;
    final side = Path()..addPolygon([base[i], base[next], top[next], top[i]], true);
    ctx.canvas.drawPath(side, Paint()..color = ctx.style.wall);
    ctx.canvas.drawPath(
      side,
      Paint()
        ..color = ctx.style.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6,
    );
  }
  final path = Path()..addPolygon(top, true);
  ctx.canvas.drawPath(
    path,
    Paint()..color = ctx.style.green,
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
  if (building.style == 'pavilion') {
    _paintPavilion(ctx, mass);
    return;
  }
  if (building.id == 'GPO') {
    _paintGpoMass(ctx, mass);
    return;
  }
  if ((building.id == 'STUDIO' || building.id == 'BADMINTON') &&
      mass.isMain) {
    // GOR Badminton memakai desain iconic Studio Utama yang diperkecil.
    _paintStudioIconic(ctx, building, mass);
    return;
  }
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
    // GPO's lobby faces the flagpole on the east side, painted below.
    if (building.id != 'GPO') _paintEntrance(ctx, building, mass);
  }
  if (ctx.showDetail && (isGpoWing || (building.id == 'GPO' && mass.isMain))) {
    _paintGpoWingFacade(ctx, mass);
  }

  final gable = building.id == 'GPO' || building.id == 'MUSEUM' || building.id == 'KANTIN';
  final landmark = building.style == 'studio' || building.id == 'BADMINTON';
  if (gable) {
    _paintGableRoof(ctx, mass);
    if (building.id == 'GPO') _paintGpoLobbyRoof(ctx, mass);
  } else if (landmark) {
    _paintLandmarkRoof(ctx, building, mass);
  } else if (building.style == 'guard') {
    _paintGuardRoof(ctx, mass);
  } else {
    _paintHipRoof(ctx, mass);
  }

  if (ctx.showDetail && !isGpoWing) {
    _paintSigns(ctx, building, mass);
  }
}

/// Face3D untuk rendering Studio Iconic (mirip drawStudioIconic di web).
class _Face3D {
  const _Face3D({
    required this.pts,
    required this.fill,
    this.stroke,
    this.lineWidth,
    this.depthBias = 0.0,
  });
  final List<Offset3D> pts;
  final Color fill;
  final Color? stroke;
  final double? lineWidth;
  final double depthBias;
}

/// 3D point untuk face sorting.
class Offset3D {
  const Offset3D(this.x, this.y, this.z);
  final double x, y, z;
}

/// Palet warna khusus Studio Iconic (sama dengan web drawStudioIconic).
class _StudioPalette {
  const _StudioPalette(this.ctx);
  final SiteFacadeContext ctx;

  Color get whiteLit => const Color(0xFFF8FAFC);
  Color get whiteSide => const Color(0xFFE2E8F0);
  Color get whiteShade => const Color(0xFFCBD5E1);
  Color get whiteUnder => const Color(0xFF94A3B8);
  Color get blueMain => const Color(0xFF1D4ED8);
  Color get blueDeep => const Color(0xFF1E3A8A);
  Color get blueBright => const Color(0xFF2563EB);
  Color get roofFront => const Color(0xFF57534E);
  Color get roofSide => const Color(0xFF44403C);
  Color get roofBack => const Color(0xFF292524);
  Color get glass => const Color(0xFF1E293B);
  Color get glassLit => const Color(0xFF334155);
  Color get outline => const Color(0xFF0F172A).withValues(alpha: 0.45);
}

/// Helper: pushBox (mirip web) - tambahkan 6 face kotak ke daftar.
void _pushBox(
  List<_Face3D> faces,
  double cx, double cy, double hw, double hd, double z0, double z1,
  {
    required Color front, required Color back, required Color left, required Color right,
    Color? top, Color? stroke, double? lineWidth, double depthBias = 0.0
  }
) {
  final x0 = cx - hw, x1 = cx + hw, y0 = cy - hd, y1 = cy + hd;
  // Front (+y, South)
  faces.add(_Face3D(pts: [
    Offset3D(x0, y1, z0), Offset3D(x1, y1, z0), Offset3D(x1, y1, z1), Offset3D(x0, y1, z1),
  ], fill: front, stroke: stroke, lineWidth: lineWidth, depthBias: depthBias));
  // Back (-y, North)
  faces.add(_Face3D(pts: [
    Offset3D(x1, y0, z0), Offset3D(x0, y0, z0), Offset3D(x0, y0, z1), Offset3D(x1, y0, z1),
  ], fill: back, stroke: stroke, lineWidth: lineWidth, depthBias: depthBias));
  // Left (-x, West)
  faces.add(_Face3D(pts: [
    Offset3D(x0, y0, z0), Offset3D(x0, y1, z0), Offset3D(x0, y1, z1), Offset3D(x0, y0, z1),
  ], fill: left, stroke: stroke, lineWidth: lineWidth, depthBias: depthBias));
  // Right (+x, East)
  faces.add(_Face3D(pts: [
    Offset3D(x1, y1, z0), Offset3D(x1, y0, z0), Offset3D(x1, y0, z1), Offset3D(x1, y1, z1),
  ], fill: right, stroke: stroke, lineWidth: lineWidth, depthBias: depthBias));
  // Top
  if (top != null) {
    faces.add(_Face3D(pts: [
      Offset3D(x0, y0, z1), Offset3D(x1, y0, z1), Offset3D(x1, y1, z1), Offset3D(x0, y1, z1),
    ], fill: top, stroke: stroke, lineWidth: lineWidth, depthBias: depthBias));
  }
}

/// Helper: pushFrustum (mirip web) - kerucut terpancung untuk atap/skirt.
void _pushFrustum(
  List<_Face3D> faces,
  double cx, double cy, double hw0, double hd0, double z0,
  double hw1, double hd1, double z1,
  {
    required Color front, required Color back, required Color left, required Color right,
    Color? top, Color? stroke, double? lineWidth, double depthBias = 0.0
  }
) {
  // Front (+y)
  faces.add(_Face3D(pts: [
    Offset3D(cx - hw0, cy + hd0, z0), Offset3D(cx + hw0, cy + hd0, z0),
    Offset3D(cx + hw1, cy + hd1, z1), Offset3D(cx - hw1, cy + hd1, z1),
  ], fill: front, stroke: stroke, lineWidth: lineWidth, depthBias: depthBias));
  // Back (-y)
  faces.add(_Face3D(pts: [
    Offset3D(cx + hw0, cy - hd0, z0), Offset3D(cx - hw0, cy - hd0, z0),
    Offset3D(cx - hw1, cy - hd1, z1), Offset3D(cx + hw1, cy - hd1, z1),
  ], fill: back, stroke: stroke, lineWidth: lineWidth, depthBias: depthBias));
  // Left (-x)
  faces.add(_Face3D(pts: [
    Offset3D(cx - hw0, cy - hd0, z0), Offset3D(cx - hw0, cy + hd0, z0),
    Offset3D(cx - hw1, cy + hd1, z1), Offset3D(cx - hw1, cy - hd1, z1),
  ], fill: left, stroke: stroke, lineWidth: lineWidth, depthBias: depthBias));
  // Right (+x)
  faces.add(_Face3D(pts: [
    Offset3D(cx + hw0, cy + hd0, z0), Offset3D(cx + hw0, cy - hd0, z0),
    Offset3D(cx + hw1, cy - hd1, z1), Offset3D(cx + hw1, cy + hd1, z1),
  ], fill: right, stroke: stroke, lineWidth: lineWidth, depthBias: depthBias));
  // Top
  if (top != null) {
    faces.add(_Face3D(pts: [
      Offset3D(cx - hw1, cy - hd1, z1), Offset3D(cx + hw1, cy - hd1, z1),
      Offset3D(cx + hw1, cy + hd1, z1), Offset3D(cx - hw1, cy + hd1, z1),
    ], fill: top, stroke: stroke, lineWidth: lineWidth, depthBias: depthBias));
  }
}

/// Balkon tengah dan gable Studio dari foto referensi sebagai face list
/// (mirip drawStudioWing web) agar ikut pengurutan kedalaman yang sama
/// dengan badan utama. Mengembalikan titik pusat papan nama TVRI.
_Mass _pushStudioWingFaces(List<_Face3D> faces, SiteBuilding b, _Mass main, _StudioPalette C) {
  final cx = b.x;
  final cy = b.y;
  final hw = b.w / 2;
  final hd = b.d / 2;
  final s = b.h / 48.0;
  final yGround = cy + hd * 0.86 + 0.35;
  final yUpper = cy + hd * 0.96 + 0.35;
  final yBalcony = cy + hd * 1.1;
  final yGable = cy + hd * 1.05;
  final balHalfTop = hw * 0.46;
  final balHalfBot = hw * 0.36;
  final zBalTop = 26 * s;
  final zBalBot = 19 * s;

  void quad(List<Offset3D> pts, Color fill, {Color? stroke, double lw = 0.5, double bias = 0.25}) {
    faces.add(_Face3D(pts: pts, fill: fill, stroke: stroke, lineWidth: lw, depthBias: bias));
  }

  // Jendela tengah tinggi di belakang balkon, dengan mullion putih seperti foto.
  quad([
    Offset3D(cx - hw * 0.38, yUpper, 20.5 * s),
    Offset3D(cx + hw * 0.38, yUpper, 20.5 * s),
    Offset3D(cx + hw * 0.38, yUpper, 28.5 * s),
    Offset3D(cx - hw * 0.38, yUpper, 28.5 * s),
  ], C.glass, stroke: C.outline, lw: 0.4, bias: 0.28);
  for (var i = 0; i <= 6; i++) {
    final mx = cx - hw * 0.38 + (hw * 0.76 * i) / 6;
    quad([
      Offset3D(mx - 0.45, yUpper + 0.22, 20.5 * s),
      Offset3D(mx + 0.45, yUpper + 0.22, 20.5 * s),
      Offset3D(mx + 0.45, yUpper + 0.22, 28.5 * s),
      Offset3D(mx - 0.45, yUpper + 0.22, 28.5 * s),
    ], C.whiteLit, lw: 0.3, bias: 0.34);
  }

  // Pintu masuk tersembunyi dan dua kolom putih penopang sudut balkon.
  quad([
    Offset3D(cx - 6.5, yGround, 0),
    Offset3D(cx + 6.5, yGround, 0),
    Offset3D(cx + 6.5, yGround, 10.5 * s),
    Offset3D(cx - 6.5, yGround, 10.5 * s),
  ], C.glass, stroke: C.outline, lw: 0.4, bias: 0.32);
  for (final side in [-1.0, 1.0]) {
    _pushBox(faces, cx + side * balHalfBot, yBalcony - 3.2, 0.95, 0.95, 0, zBalBot,
        front: C.whiteLit, back: C.whiteShade, left: C.whiteSide, right: C.whiteLit,
        stroke: C.outline, lineWidth: 0.45, depthBias: 0.3);
  }

  // Permukaan slab balkon, terbaca dari atas sebagai strip teras di selatan dinding.
  quad([
    Offset3D(cx - balHalfTop, yUpper - 1, zBalTop),
    Offset3D(cx + balHalfTop, yUpper - 1, zBalTop),
    Offset3D(cx + balHalfTop, yBalcony, zBalTop),
    Offset3D(cx - balHalfTop, yBalcony, zBalTop),
  ], C.whiteSide, stroke: C.outline, lw: 0.5, bias: 0.3);
  // Fascia depan trapesium: lebar di atas, menyempit di bawah (foto).
  quad([
    Offset3D(cx - balHalfTop, yBalcony, zBalTop),
    Offset3D(cx + balHalfTop, yBalcony, zBalTop),
    Offset3D(cx + balHalfBot, yBalcony - 2.2, zBalBot),
    Offset3D(cx - balHalfBot, yBalcony - 2.2, zBalBot),
  ], C.whiteLit, stroke: C.outline, lw: 0.6, bias: 0.45);
  // Garis trim biru tepat di bawah tepi atas fascia.
  quad([
    Offset3D(cx - balHalfTop + 0.8, yBalcony + 0.18, zBalTop - 1.1 * s),
    Offset3D(cx + balHalfTop - 0.8, yBalcony + 0.18, zBalTop - 1.1 * s),
    Offset3D(cx + balHalfTop - 0.8, yBalcony + 0.18, zBalTop),
    Offset3D(cx - balHalfTop + 0.8, yBalcony + 0.18, zBalTop),
  ], C.blueMain, stroke: C.blueDeep, lw: 0.4, bias: 0.5);
  for (final side in [-1.0, 1.0]) {
    quad([
      Offset3D(cx + side * balHalfTop, yUpper, zBalTop),
      Offset3D(cx + side * balHalfTop, yBalcony, zBalTop),
      Offset3D(cx + side * balHalfBot, yBalcony - 2.2, zBalBot),
      Offset3D(cx + side * balHalfBot, yUpper, zBalBot),
    ], C.whiteSide, stroke: C.outline, lw: 0.5, bias: 0.35);
  }
  // Bagian bawah miring kembali ke dinding.
  quad([
    Offset3D(cx - balHalfBot, yBalcony - 2.2, zBalBot),
    Offset3D(cx + balHalfBot, yBalcony - 2.2, zBalBot),
    Offset3D(cx + balHalfBot, yUpper, zBalBot),
    Offset3D(cx - balHalfBot, yUpper, zBalBot),
  ], C.whiteShade, stroke: C.outline, lw: 0.5, bias: 0.12);
  // Banner kegiatan tergantung di depan balkon, seperti pada foto.
  quad([
    Offset3D(cx - hw * 0.24, yBalcony + 0.3, 20.2 * s),
    Offset3D(cx + hw * 0.24, yBalcony + 0.3, 20.2 * s),
    Offset3D(cx + hw * 0.24, yBalcony + 0.3, 25.2 * s),
    Offset3D(cx - hw * 0.24, yBalcony + 0.3, 25.2 * s),
  ], const Color(0xFFF6A17C), stroke: const Color(0xFFC2410C), lw: 0.5, bias: 0.55);

  // Penyangga biru bentuk chevron di kedua sisi balkon: turun-keluar dari
  // gable, lalu turun-masuk ke facade, membentuk strut lutut runcing di foto.
  for (final side in [-1.0, 1.0]) {
    final kx = cx + side * (balHalfTop + 1.2);
    quad([
      Offset3D(cx + side * hw * 0.16, yGable + 0.4, 35 * s),
      Offset3D(cx + side * hw * 0.16, yGable + 0.4, 32.4 * s),
      Offset3D(kx, yBalcony + 0.25, zBalTop + 0.8),
      Offset3D(kx, yBalcony + 0.25, zBalTop + 3.4),
    ], C.blueMain, stroke: C.blueDeep, lw: 0.5, bias: 0.5);
    quad([
      Offset3D(cx + side * hw * 0.22, yUpper + 1.2, 13 * s),
      Offset3D(cx + side * hw * 0.22, yUpper + 1.2, 15.8 * s),
      Offset3D(kx, yBalcony + 0.25, zBalTop + 0.8),
      Offset3D(kx, yBalcony + 0.25, zBalTop - 1.8),
    ], C.blueMain, stroke: C.blueDeep, lw: 0.5, bias: 0.5);
  }

  // Gable tengah besar di atas balkon dengan bargeboard biru dan papan nama
  // TVRI, menjorok keluar dari atap limasan utama seperti pada foto.
  final gableHalf = hw * 0.4;
  final gableBaseZ = 26.5 * s;
  final gableApexZ = 48 * s;
  for (final side in [-1.0, 1.0]) {
    quad([
      Offset3D(cx + side * (gableHalf + 1.8), yGable - 0.25, gableBaseZ - 0.6),
      Offset3D(cx, yGable - 0.25, gableApexZ + 1.4),
      Offset3D(cx, yGable - hd * 0.22, gableApexZ - 6.5 * s),
      Offset3D(cx + side * (gableHalf + 1.8), yGable - hd * 0.22, gableBaseZ + 3.5 * s),
    ], C.roofSide, stroke: C.roofBack, lw: 0.6, bias: 0.18);
  }
  quad([
    Offset3D(cx - gableHalf - 1.8, yGable - 0.1, gableBaseZ - 0.6),
    Offset3D(cx + gableHalf + 1.8, yGable - 0.1, gableBaseZ - 0.6),
    Offset3D(cx, yGable - 0.1, gableApexZ + 1.4),
  ], C.blueMain, stroke: C.blueDeep, lw: 0.6, bias: 0.42);
  quad([
    Offset3D(cx - gableHalf, yGable + 0.25, gableBaseZ),
    Offset3D(cx + gableHalf, yGable + 0.25, gableBaseZ),
    Offset3D(cx, yGable + 0.25, gableApexZ),
  ], C.whiteLit, stroke: C.outline, lw: 0.5, bias: 0.48);
  quad([
    Offset3D(cx - 9.5, yGable + 0.55, 34 * s),
    Offset3D(cx + 9.5, yGable + 0.55, 34 * s),
    Offset3D(cx + 9.5, yGable + 0.55, 39.5 * s),
    Offset3D(cx - 9.5, yGable + 0.55, 39.5 * s),
  ], C.whiteLit, stroke: C.blueMain, lw: 0.6, bias: 0.58);

  // Pusat papan nama: teks digambar di _paintStudioIconic pada
  // (wing.x, wing.y + wing.d/2 + 0.35, wing.h + 2.4), jadi d = 0 dan
  // h = 34.4*s menempatkannya di tengah papan pada z = 36.8*s.
  return _Mass(cx, yGable + 0.3, 0, 0, 34.4 * s, false);
}

/// Menggambar Studio Iconic (Gedung Studio Utama) - port penuh dari drawStudioIconic web.
/// 7 lapis geometri: base, kantilever, lantai 2, rusuk ekoskeleton, atap limasan utama,
/// clerestory neck + rusuk atas, atap piramida puncak + spire.
void _paintStudioIconic(SiteFacadeContext ctx, SiteBuilding building, _Mass mass) {
  final c = ctx.canvas;
  final cx = mass.x, cy = mass.y;
  final hw = mass.w / 2, hd = mass.d / 2;
  final s = mass.h / 48.0; // height scale factor (1.0 at h=48)
  final C = _StudioPalette(ctx);

  final faces = <_Face3D>[];

  // Soft ground shadow, sama seperti massa generik.
  final shadowCorners = _corners(mass.x, mass.y, mass.w, mass.d);
  ctx.canvas.drawPath(
    Path()..addPolygon(shadowCorners.map((p) => ctx.project(p, 0)).toList(), true),
    Paint()
      ..color = (ctx.overSatellite
              ? const Color(0xFF0F172A)
              : ctx.style.outline)
          .withValues(alpha: ctx.overSatellite ? 0.28 : 0.16),
  );

  // 1. Ground floor recessed base (z = 0..15)
  final w1 = hw * 0.9, d1 = hd * 0.86, z1 = 15 * s;
  _pushBox(faces, cx, cy, w1, d1, 0, z1,
      front: C.whiteSide, back: C.whiteShade, left: C.whiteShade, right: C.whiteSide,
      stroke: C.outline, lineWidth: 0.7);

  // Ground floor dark windows & blue pilasters
  final winW = hw * 0.76, winD = hd * 0.72;
  _pushBox(faces, cx, cy, winW, d1 + 0.25, 3 * s, 11.5 * s,
      front: C.glass, back: C.glass, left: C.glass, right: C.glass, depthBias: 0.15);
  _pushBox(faces, cx, cy, w1 + 0.25, winD, 3 * s, 11.5 * s,
      front: C.glass, back: C.glass, left: C.glass, right: C.glass, depthBias: 0.15);

  // 2. Cantilevered 2nd-floor angled balcony skirt (z = 15..20)
  final w2 = hw * 1.01, d2 = hd * 1.01, z2 = 20 * s;
  _pushFrustum(faces, cx, cy, w1, d1, z1, w2, d2, z2,
      front: C.whiteLit, back: C.whiteShade, left: C.whiteSide, right: C.whiteSide,
      top: C.whiteSide, stroke: C.outline, lineWidth: 0.7);

  // 3. 2nd-floor perimeter walls & horizontal window bands (z = 20..29)
  final w2Wall = hw * 0.96, d2Wall = hd * 0.96, z3 = 29 * s;
  _pushBox(faces, cx, cy, w2Wall, d2Wall, z2, z3,
      front: C.whiteLit, back: C.whiteShade, left: C.whiteSide, right: C.whiteSide,
      stroke: C.outline, lineWidth: 0.7);
  // 2nd-floor continuous glass window band
  _pushBox(faces, cx, cy, hw * 0.9, d2Wall + 0.3, 22 * s, 27.2 * s,
      front: C.glassLit, back: C.glass, left: C.glass, right: C.glassLit,
      stroke: C.whiteLit, lineWidth: 0.5, depthBias: 0.2);
  _pushBox(faces, cx, cy, w2Wall + 0.3, hd * 0.88, 22 * s, 27.2 * s,
      front: C.glassLit, back: C.glass, left: C.glass, right: C.glassLit,
      stroke: C.whiteLit, lineWidth: 0.5, depthBias: 0.2);

  // 4. Iconic royal blue angled exoskeleton ribs along front, back, left, right
  const ribHalfT = 1.25;
  final ribXPositions = [-52.0, -37.0, -23.0, 23.0, 37.0, 52.0]
      .map((rx) => (rx / 62.0) * hw).toList();
  for (final rx in ribXPositions) {
    for (final dir in [1.0, -1.0]) {
      final yBase = cy + dir * (d1 + 0.6);
      final yKnuckle = cy + dir * (hd * 1.055);
      final yEave = cy + dir * (hd * 1.015);
      final mainCol = dir == 1.0 ? C.blueMain : C.blueDeep;
      // Lower outward-angled strut (z = 0..20)
      faces.add(_Face3D(pts: [
        Offset3D(cx + rx - ribHalfT, yBase, 0),
        Offset3D(cx + rx + ribHalfT, yBase, 0),
        Offset3D(cx + rx + ribHalfT, yKnuckle, z2),
        Offset3D(cx + rx - ribHalfT, yKnuckle, z2),
      ], fill: mainCol, stroke: C.blueDeep, lineWidth: 0.5, depthBias: 0.45));
      // Upper inward-angled strut (z = 20..29)
      faces.add(_Face3D(pts: [
        Offset3D(cx + rx - ribHalfT, yKnuckle, z2),
        Offset3D(cx + rx + ribHalfT, yKnuckle, z2),
        Offset3D(cx + rx + ribHalfT, yEave, z3),
        Offset3D(cx + rx - ribHalfT, yEave, z3),
      ], fill: C.blueBright, stroke: C.blueDeep, lineWidth: 0.5, depthBias: 0.45));
    }
  }

  final ribYPositions = [-38.0, -20.0, 0.0, 20.0, 38.0]
      .map((ry) => (ry / 52.0) * hd).toList();
  for (final ry in ribYPositions) {
    for (final dir in [1.0, -1.0]) {
      final xBase = cx + dir * (w1 + 0.6);
      final xKnuckle = cx + dir * (hw * 1.05);
      final xEave = cx + dir * (hw * 1.01);
      faces.add(_Face3D(pts: [
        Offset3D(xBase, cy + ry - ribHalfT, 0),
        Offset3D(xBase, cy + ry + ribHalfT, 0),
        Offset3D(xKnuckle, cy + ry + ribHalfT, z2),
        Offset3D(xKnuckle, cy + ry - ribHalfT, z2),
      ], fill: C.blueDeep, stroke: C.blueDeep, lineWidth: 0.5, depthBias: 0.45));
      faces.add(_Face3D(pts: [
        Offset3D(xKnuckle, cy + ry - ribHalfT, z2),
        Offset3D(xKnuckle, cy + ry + ribHalfT, z2),
        Offset3D(xEave, cy + ry + ribHalfT, z3),
        Offset3D(xEave, cy + ry - ribHalfT, z3),
      ], fill: C.blueMain, stroke: C.blueDeep, lineWidth: 0.5, depthBias: 0.45));
    }
  }

  // 5. Lower main hipped/limasan roof (z = 29..47)
  final wRoof1Bot = hw * 1.05, dRoof1Bot = hd * 1.05;
  final wRoof1Top = hw * 0.6, dRoof1Top = hd * 0.56, z4 = 47 * s;
  _pushFrustum(faces, cx, cy, wRoof1Bot, dRoof1Bot, z3, wRoof1Top, dRoof1Top, z4,
      front: C.roofFront, back: C.roofBack, left: C.roofSide, right: C.roofSide,
      top: C.whiteLit, stroke: C.roofBack, lineWidth: 0.9);

  // 6. Upper clerestory white neck & blue vertical ribs (z = 47..55)
  final wNeck = hw * 0.56, dNeck = hd * 0.52, z5 = 55 * s;
  _pushBox(faces, cx, cy, wNeck, dNeck, z4, z5,
      front: C.whiteLit, back: C.whiteShade, left: C.whiteSide, right: C.whiteSide,
      stroke: C.outline, lineWidth: 0.7);

  // Royal blue vertical ribs on upper clerestory
  final upperRibX = [-24.0, -12.0, 0.0, 12.0, 24.0]
      .map((rx) => (rx / 62.0) * hw).toList();
  for (final rx in upperRibX) {
    for (final dir in [1.0, -1.0]) {
      final yWall = cy + dir * (dNeck + 0.45);
      faces.add(_Face3D(pts: [
        Offset3D(cx + rx - 1.0, yWall, z4),
        Offset3D(cx + rx + 1.0, yWall, z4),
        Offset3D(cx + rx + 1.0, yWall, z5),
        Offset3D(cx + rx - 1.0, yWall, z5),
      ], fill: dir == 1.0 ? C.blueMain : C.blueDeep, depthBias: 0.3));
    }
  }
  // Corner diagonal blue fins on upper tier
  for (final sx in [-1.0, 1.0]) {
    for (final sy in [-1.0, 1.0]) {
      faces.add(_Face3D(pts: [
        Offset3D(cx + sx * (wNeck + 4.5), cy + sy * (dNeck + 0.5), z4),
        Offset3D(cx + sx * wNeck, cy + sy * (dNeck + 0.5), z4),
        Offset3D(cx + sx * wNeck, cy + sy * (dNeck + 0.5), z5),
      ], fill: sy == 1.0 ? C.blueMain : C.blueDeep, depthBias: 0.35));
    }
  }

  // 7. Upper pyramid roof & white cornice (z = 55..71)
  final wRoof2Bot = hw * 0.61, dRoof2Bot = hd * 0.57;
  final wRoof2Top = hw * 0.14, dRoof2Top = hd * 0.13, z6 = 71 * s;
  _pushFrustum(faces, cx, cy, wRoof2Bot, dRoof2Bot, z5, wRoof2Top, dRoof2Top, z6,
      front: C.roofFront, back: C.roofBack, left: C.roofSide, right: C.roofSide,
      top: C.whiteLit, stroke: C.roofBack, lineWidth: 0.9);

  // 8. Balkon tengah dan gable TVRI menyatu ke face list yang sama agar
  // terurut kedalaman bersama.
  final wing = _pushStudioWingFaces(faces, building, mass, C);

  // Sort faces back-to-front by view depth (mirip web viewDepth)
  final cosPitch = math.cos(ctx.pitch);
  final sinPitch = math.sin(ctx.pitch);
  faces.sort((a, b) {
    double avgDepth(List<Offset3D> pts) {
      double sum = 0;
      for (final p in pts) {
        sum += ctx.depth(Offset(p.x, p.y)) * cosPitch + p.z * sinPitch;
      }
      return sum / pts.length;
    }
    return (avgDepth(a.pts) + a.depthBias).compareTo(avgDepth(b.pts) + b.depthBias);
  });

  // Render all faces (single Paint dipakai ulang agar ratusan face per frame
  // tidak membuat alokasi baru selama rotasi).
  final fillPaint = Paint();
  final strokePaint = Paint()..style = PaintingStyle.stroke;
  for (final face in faces) {
    final path = Path();
    final projected = face.pts.map((p) => ctx.project(Offset(p.x, p.y), p.z)).toList();
    path.addPolygon(projected, true);
    fillPaint.color = face.fill;
    c.drawPath(path, fillPaint);
    if (face.stroke != null) {
      strokePaint.color = face.stroke!;
      strokePaint.strokeWidth = face.lineWidth ?? 0.75;
      c.drawPath(path, strokePaint);
    }
  }

  if (ctx.showFineDetail) {
    _centeredText(
      ctx,
      'TVRI',
      ctx.project(Offset(wing.x, wing.y + wing.d / 2 + 0.35), wing.h + 2.4),
      C.blueDeep,
      math.max(5, 2.0 * ctx.zoom),
    );
  }

  // 10. Royal blue skeletal pinnacle crown & lightning spire at roof apex (z = 71..84)
  final zApex = 77 * s, zSpire = 84 * s;
  final apexPt = ctx.project(Offset(cx, cy), zApex);
  final spirePt = ctx.project(Offset(cx, cy), zSpire);
  final crownCorners = [
    ctx.project(Offset(cx - wRoof2Top * 0.85, cy - dRoof2Top * 0.85), z6),
    ctx.project(Offset(cx + wRoof2Top * 0.85, cy - dRoof2Top * 0.85), z6),
    ctx.project(Offset(cx + wRoof2Top * 0.85, cy + dRoof2Top * 0.85), z6),
    ctx.project(Offset(cx - wRoof2Top * 0.85, cy + dRoof2Top * 0.85), z6),
  ];

  // Translucent royal blue pyramid panels + crisp blue frame struts
  for (var i = 0; i < 4; i++) {
    final next = (i + 1) % 4;
    final tri = Path()
      ..moveTo(crownCorners[i].dx, crownCorners[i].dy)
      ..lineTo(crownCorners[next].dx, crownCorners[next].dy)
      ..lineTo(apexPt.dx, apexPt.dy)
      ..close();
    c.drawPath(tri, Paint()..color = C.blueMain.withValues(alpha: 0.35));
    c.drawPath(tri, Paint()
      ..color = C.blueBright
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.1, 1.4 * ctx.zoom));
  }
  // Lightning rod spire
  c.drawLine(apexPt, spirePt, Paint()
    ..color = C.whiteLit
    ..strokeWidth = math.max(1, 1.2 * ctx.zoom)
    ..style = PaintingStyle.stroke);

  // Selection highlight ring around roof eave when selected (optional)
  // if (selected) { ... }
}

/// GPO mengikuti renderer web dari foto close-up: ruangan lantai 2 yang
/// menjorok di atas balkon lobby, jendela kembar mengapit papan TVRI,
/// parapet berlubang slot, empat kolom berornamen, lalu atap pelana dengan
/// skirt eave lebar di bawahnya.
void _paintGpoMass(SiteFacadeContext ctx, _Mass m) {
  final c = ctx.canvas;
  final xE = m.x + m.w / 2;
  final y0 = m.y - m.d / 2;
  final y1 = m.y + m.d / 2;
  final h = m.h;
  final signZ0 = h * 0.46;
  final signZ1 = h * 0.64;
  Offset p(double x, double y, double z) => ctx.project(Offset(x, y), z);
  final fillPaint = Paint();
  final strokePaint = Paint()..style = PaintingStyle.stroke;
  void quad(List<Offset> pts, Color fill, [Color? stroke, double lw = 0.5]) {
    final path = Path()..addPolygon(pts, true);
    fillPaint.color = fill;
    c.drawPath(path, fillPaint);
    if (stroke != null) {
      strokePaint.color = stroke;
      strokePaint.strokeWidth = lw;
      c.drawPath(path, strokePaint);
    }
  }

  _box(ctx, m.x, m.y, m.w, m.d, 0, h,
      wall: ctx.style.wallLight, side: ctx.style.wall);

  // Pintu kaca masuk di sisi timur (menghadap tiang bendera).
  quad([
    p(xE + 0.08, m.y - 9, 0),
    p(xE + 0.08, m.y + 9, 0),
    p(xE + 0.08, m.y + 9, signZ0 - 1.6),
    p(xE + 0.08, m.y - 9, signZ0 - 1.6),
  ], ctx.style.glass, ctx.style.outline, 0.4);

  // Ruangan lantai 2 yang menjorok di atas balkon lobby (foto): bay selebar
  // 46 di atas slab balkon, membawa jendela kembar dan papan nama di timurnya.
  _box(ctx, xE + 2.75, m.y, 5.5, 46, signZ0 - 0.7, h - 1.2,
      wall: ctx.style.wallLight, side: ctx.style.wall);
  final bayWinZ0 = signZ0 + 3.4;
  final bayWinZ1 = h - 3.8;
  for (final side in const [-1.0, 1.0]) {
    final gy = m.y + side * 15;
    quad([
      p(xE + 5.62, gy - 5.5, bayWinZ0),
      p(xE + 5.62, gy + 5.5, bayWinZ0),
      p(xE + 5.62, gy + 5.5, bayWinZ1),
      p(xE + 5.62, gy - 5.5, bayWinZ1),
    ], ctx.style.glass, ctx.style.accentDeep, 0.5);
    quad([
      p(xE + 5.68, gy - 0.55, bayWinZ0),
      p(xE + 5.68, gy + 0.55, bayWinZ0),
      p(xE + 5.68, gy + 0.55, bayWinZ1),
      p(xE + 5.68, gy - 0.55, bayWinZ1),
    ], ctx.style.wallLight);
    final zMid = (bayWinZ0 + bayWinZ1) / 2;
    quad([
      p(xE + 5.68, gy - 5.5, zMid - 0.55),
      p(xE + 5.68, gy + 5.5, zMid - 0.55),
      p(xE + 5.68, gy + 5.5, zMid + 0.55),
      p(xE + 5.68, gy - 5.5, zMid + 0.55),
    ], ctx.style.wallLight);
    final cheekY = m.y + side * 23.18;
    quad([
      p(xE + 0.8, cheekY, bayWinZ0),
      p(xE + 4.9, cheekY, bayWinZ0),
      p(xE + 4.9, cheekY, bayWinZ1),
      p(xE + 0.8, cheekY, bayWinZ1),
    ], ctx.style.glassLit, ctx.style.wallLight, 0.4);
  }
  // Jendela timur atas/bawah di luar bay agar sayap tidak kosong.
  for (final r in [(y0 + 3, m.y - 26), (m.y + 26, y1 - 3)]) {
    final wy0 = r.$1, wy1 = r.$2;
    quad([
      p(xE + 0.1, wy0, signZ1 + 2),
      p(xE + 0.1, wy1, signZ1 + 2),
      p(xE + 0.1, wy1, h - 2.2),
      p(xE + 0.1, wy0, h - 2.2),
    ], ctx.style.glassLit, ctx.style.wallLight, 0.4);
    quad([
      p(xE + 0.14, (wy0 + wy1) / 2 - 0.3, signZ1 + 2),
      p(xE + 0.14, (wy0 + wy1) / 2 + 0.3, signZ1 + 2),
      p(xE + 0.14, (wy0 + wy1) / 2 + 0.3, h - 2.2),
      p(xE + 0.14, (wy0 + wy1) / 2 - 0.3, h - 2.2),
    ], ctx.style.wallLight);
    quad([
      p(xE + 0.1, wy0, 2.5),
      p(xE + 0.1, wy1, 2.5),
      p(xE + 0.1, wy1, signZ0 - 3.5),
      p(xE + 0.1, wy0, signZ0 - 3.5),
    ], ctx.style.glassLit, ctx.style.accent, 0.5);
  }
  quad([
    p(m.x - m.w / 2 + 2, y1 + 0.1, signZ1 + 2),
    p(m.x + m.w / 2 - 2, y1 + 0.1, signZ1 + 2),
    p(m.x + m.w / 2 - 2, y1 + 0.1, h - 2.2),
    p(m.x - m.w / 2 + 2, y1 + 0.1, h - 2.2),
  ], ctx.style.glassLit, ctx.style.wallLight, 0.4);
  for (var i = 1; i < 3; i++) {
    final wx = m.x - m.w / 2 + 2 + ((m.w - 4) * i) / 3;
    quad([
      p(wx - 0.3, y1 + 0.14, signZ1 + 2),
      p(wx + 0.3, y1 + 0.14, signZ1 + 2),
      p(wx + 0.3, y1 + 0.14, h - 2.2),
      p(wx - 0.3, y1 + 0.14, h - 2.2),
    ], ctx.style.wallLight);
  }

  // Papan nama TVRI sempit di tengah dinding ruangan, diapit jendela kembar.
  quad([
    p(xE + 5.66, m.y - 10.5, signZ0 + 2.6),
    p(xE + 5.66, m.y + 10.5, signZ0 + 2.6),
    p(xE + 5.66, m.y + 10.5, signZ0 + 7.6),
    p(xE + 5.66, m.y - 10.5, signZ0 + 7.6),
  ], ctx.style.wallLight, ctx.style.accent, 0.7);
  if (ctx.showFineDetail) {
    _centeredText(
      ctx,
      'TVRI',
      p(xE + 5.8, m.y, signZ0 + 5.1),
      const Color(0xFF1E3A8A),
      math.max(8, 3.0 * ctx.zoom),
    );
  }

  // Empat kolom portico putih berornamen biru: pasangan luar di sudut balkon
  // dan pasangan dalam mengapit pintu lobby.
  for (final off in const [-21.0, -12.0, 12.0, 21.0]) {
    final cy = m.y + off;
    _box(ctx, xE + 7.8, cy, 3.0, 3.2, 0, signZ0 - 0.7,
        wall: ctx.style.wallLight, side: ctx.style.wall);
    for (var k = 0; k < 3; k++) {
      final oy = cy + (k - 1) * 0.6;
      quad([
        p(xE + 9.35, oy - 0.18, 1.2),
        p(xE + 9.35, oy + 0.18, 1.2),
        p(xE + 9.35, oy + 0.18, signZ0 - 1.4),
        p(xE + 9.35, oy - 0.18, signZ0 - 1.4),
      ], ctx.style.accent, ctx.style.accentDeep, 0.25);
    }
  }

  // Slab balkon lobby di bawah ruangan lantai 2 yang menjorok seperti foto.
  _box(ctx, xE + 4.75, m.y, 9.5, 46, signZ0 - 1.8, signZ0 - 0.7,
      wall: ctx.style.wallLight, side: ctx.style.wallShade);
  quad([
    p(xE + 9.55, m.y - 22.6, signZ0 - 1.8),
    p(xE + 9.55, m.y + 22.6, signZ0 - 1.8),
    p(xE + 9.55, m.y + 22.6, signZ0 - 0.7),
    p(xE + 9.55, m.y - 22.6, signZ0 - 0.7),
  ], ctx.style.accent, ctx.style.accentDeep, 0.3);
  // Dentil kecil di bawah tepi depan slab, terlihat pada foto close-up.
  for (var sy = -21; sy <= 21; sy += 3) {
    quad([
      p(xE + 9.52, m.y + sy - 0.5, signZ0 - 2.75),
      p(xE + 9.52, m.y + sy + 0.5, signZ0 - 2.75),
      p(xE + 9.52, m.y + sy + 0.5, signZ0 - 1.8),
      p(xE + 9.52, m.y + sy - 0.5, signZ0 - 1.8),
    ], ctx.style.wallLight);
  }

  // Parapet balkon di atas kanopi, seperti pada foto.
  _box(ctx, xE + 9.2, m.y, 0.6, 46, signZ0 - 0.7, signZ0 + 2.5,
      wall: ctx.style.wallLight, side: ctx.style.wall);
  for (final side in const [-1.0, 1.0]) {
    _box(ctx, xE + 4.75, m.y + side * 23, 9.5, 0.6, signZ0 - 0.7, signZ0 + 2.5,
        wall: ctx.style.wallLight, side: ctx.style.wall);
  }

  // Slot vertikal pada parapet balkon (depan dan kedua sisi), khas GPO.
  for (var sy = -20; sy <= 20; sy += 4) {
    quad([
      p(xE + 9.56, m.y + sy - 0.55, signZ0 + 0.3),
      p(xE + 9.56, m.y + sy + 0.55, signZ0 + 0.3),
      p(xE + 9.56, m.y + sy + 0.55, signZ0 + 1.9),
      p(xE + 9.56, m.y + sy - 0.55, signZ0 + 1.9),
    ], ctx.style.glass);
  }
  for (final side in const [-1.0, 1.0]) {
    final slotY = m.y + side * 23.38;
    for (var sx = 1.8; sx <= 8.2; sx += 2.4) {
      quad([
        p(xE + sx - 0.55, slotY, signZ0 + 0.3),
        p(xE + sx + 0.55, slotY, signZ0 + 0.3),
        p(xE + sx + 0.55, slotY, signZ0 + 1.9),
        p(xE + sx - 0.55, slotY, signZ0 + 1.9),
      ], ctx.style.glass);
    }
  }

  // Banner kegiatan lebar tergantung di depan parapet balkon.
  quad([
    p(xE + 9.85, m.y - 13, signZ0 - 2.2),
    p(xE + 9.85, m.y + 13, signZ0 - 2.2),
    p(xE + 9.85, m.y + 13, signZ0 + 2.8),
    p(xE + 9.85, m.y - 13, signZ0 + 2.8),
  ], const Color(0xFF7DD3FC), ctx.style.accentDeep, 0.5);

  // Balok segitiga biru di bawah tepi atap sisi timur dan kedua ujung pelana.
  for (final ty in const [-24.0, -12.0, 0.0, 12.0, 24.0]) {
    quad([
      p(xE + 0.12, m.y + ty - 0.8, h - 7.4),
      p(xE + 0.12, m.y + ty + 0.8, h - 7.4),
      p(xE + 10.8, m.y + ty + 0.8, h - 3.6),
      p(xE + 10.8, m.y + ty - 0.8, h - 3.6),
    ], ctx.style.accent, ctx.style.accentDeep, 0.4);
  }
  for (final tx in const [-16.0, 0.0, 16.0]) {
    quad([
      p(m.x + tx - 0.8, y1 + 1.2, h - 0.6),
      p(m.x + tx + 0.8, y1 + 1.2, h - 0.6),
      p(m.x + tx + 0.8, y1 + 0.1, h - 6.8),
      p(m.x + tx - 0.8, y1 + 0.1, h - 6.8),
    ], ctx.style.accent, ctx.style.accentDeep, 0.4);
    quad([
      p(m.x + tx - 0.8, y0 - 1.2, h - 0.6),
      p(m.x + tx + 0.8, y0 - 1.2, h - 0.6),
      p(m.x + tx + 0.8, y0 - 0.1, h - 6.8),
      p(m.x + tx - 0.8, y0 - 0.1, h - 6.8),
    ], ctx.style.accent, ctx.style.accentDeep, 0.4);
  }

  _paintGableRoof(ctx, m);
  // Garis biru di sepanjang tepi atap (ciri fasad GPO di foto).
  ctx.canvas.drawPath(
    Path()
      ..addPolygon([
        p(m.x - m.w / 2, y0, h),
        p(m.x + m.w / 2, y0, h),
        p(m.x + m.w / 2, y1, h),
        p(m.x - m.w / 2, y1, h),
      ], true),
    Paint()
      ..color = ctx.style.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4,
  );
  // Lis biru sepanjang tepi miring pelana (bargeboard) seperti pada foto.
  final zRidge = h + (math.min(m.w, m.d) * 0.3).clamp(3.0, 8.0);
  final barge = Paint()
    ..color = ctx.style.accent
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2
    ..strokeCap = StrokeCap.round;
  for (final edgeY in [y0 - 1.2, y1 + 1.2]) {
    final pts = [
      p(m.x - m.w / 2 - 1.2, edgeY, h),
      p(m.x, edgeY, zRidge),
      p(m.x + m.w / 2 + 1.2, edgeY, h),
    ];
    c.drawPath(Path()..addPolygon(pts, false), barge);
  }
  // Skirt eave gelap lebar di atas ruangan lantai 2, menjorok melewati depan
  // balkon dengan penyangga biru (foto close-up), di bawah pelana utama.
  quad([
    p(xE - 1.2, m.y - 30, h - 0.6),
    p(xE + 11, m.y - 30, h - 3.4),
    p(xE + 11, m.y + 30, h - 3.4),
    p(xE - 1.2, m.y + 30, h - 0.6),
  ], ctx.style.roof, ctx.style.outline, 0.5);
  quad([
    p(xE + 11.05, m.y - 30, h - 5.4),
    p(xE + 11.05, m.y + 30, h - 5.4),
    p(xE + 11.05, m.y + 30, h - 3.4),
    p(xE + 11.05, m.y - 30, h - 3.4),
  ], ctx.style.accentDeep, ctx.style.outline, 0.4);
}

/// Open pavilion: four corner posts carrying a roof, without walls.
void _paintPavilion(SiteFacadeContext ctx, _Mass mass) {
  final corners = _corners(mass.x, mass.y, mass.w, mass.d);
  final base = corners.map((p) => ctx.project(p, 0)).toList();
  ctx.canvas.drawPath(
    Path()..addPolygon(base, true),
    Paint()..color = ctx.style.outline.withValues(alpha: 0.12),
  );
  final post = math.min(2.4, math.min(mass.w, mass.d) * 0.16);
  for (final corner in corners) {
    _box(
      ctx,
      corner.dx,
      corner.dy,
      post,
      post,
      0,
      mass.h,
      wall: ctx.style.wallLight,
      side: ctx.style.wall,
    );
  }
  _hipRoof(
    ctx,
    mass.x,
    mass.y,
    mass.w * 1.06,
    mass.d * 1.06,
    mass.h,
    2.8,
    bottom: ctx.style.roof,
    top: ctx.style.roofShade,
  );
}

/// Pos satpam: atap limasan tile gelap dengan overhang dalam dan fascia putih.
void _paintGuardRoof(SiteFacadeContext ctx, _Mass mass) {
  _hipRoof(
    ctx,
    mass.x,
    mass.y,
    mass.w * 1.18,
    mass.d * 1.18,
    mass.h,
    5.0,
    bottom: ctx.style.roofShade,
    top: ctx.style.roof,
  );

  if (!ctx.showDetail) return;

  final x0 = mass.x - mass.w * 0.59, x1 = mass.x + mass.w * 0.59;
  final y = mass.y + mass.d * 0.59;
  ctx.canvas.drawPath(
    Path()
      ..addPolygon([
        ctx.project(Offset(x0, y), mass.h),
        ctx.project(Offset(x1, y), mass.h),
        ctx.project(Offset(x1, y), mass.h - 1.2),
        ctx.project(Offset(x0, y), mass.h - 1.2),
      ], true),
    Paint()..color = ctx.style.wallLight,
  );
}

/// Javanese-style hip (limasan) roof for ordinary buildings.
void _paintHipRoof(SiteFacadeContext ctx, _Mass mass) {
  final peak = (math.min(mass.w, mass.d) * 0.22).clamp(3.0, 7.0);
  _hipRoof(
    ctx,
    mass.x,
    mass.y,
    mass.w,
    mass.d,
    mass.h,
    peak,
    bottom: ctx.style.roof,
    top: ctx.style.roofShade,
  );
}

/// Triangular (gable) roof: two slopes meeting at a ridge on the long axis.
void _paintGableRoof(SiteFacadeContext ctx, _Mass mass) {
  final x0 = mass.x - mass.w / 2, x1 = mass.x + mass.w / 2;
  final y0 = mass.y - mass.d / 2, y1 = mass.y + mass.d / 2;
  final zE = mass.h;
  final zR = mass.h + (math.min(mass.w, mass.d) * 0.3).clamp(3.0, 8.0);
  final ridgeAlongY = mass.d >= mass.w;
  const ov = 1.2;
  final rx0 = x0 - ov, rx1 = x1 + ov, ry0 = y0 - ov, ry1 = y1 + ov;
  final roof = Paint()..color = ctx.style.roof;
  final shade = Paint()..color = ctx.style.roofShade;
  final gable = Paint()..color = ctx.style.wallLight;
  final gableShade = Paint()..color = ctx.style.wall;
  Offset p(double x, double y, double z) => ctx.project(Offset(x, y), z);
  void quad(List<Offset> pts, Paint paint) {
    ctx.canvas.drawPath(Path()..addPolygon(pts, true), paint);
  }

  // Same anti-transparency fill as the hip roof: the full eave rectangle.
  quad([
    p(rx0, ry0, zE),
    p(rx1, ry0, zE),
    p(rx1, ry1, zE),
    p(rx0, ry1, zE),
  ], roof);

  if (ridgeAlongY) {
    quad([p(rx0, ry0, zE), p(rx0, ry1, zE), p(mass.x, y1, zR), p(mass.x, y0, zR)], shade);
    quad([p(rx1, ry1, zE), p(rx1, ry0, zE), p(mass.x, y0, zR), p(mass.x, y1, zR)], roof);
    quad([p(x1, y0, zE), p(x0, y0, zE), p(mass.x, y0, zR)], gableShade);
    quad([p(x0, y1, zE), p(x1, y1, zE), p(mass.x, y1, zR)], gable);
  } else {
    quad([p(rx1, ry0, zE), p(rx0, ry0, zE), p(x0, mass.y, zR), p(x1, mass.y, zR)], shade);
    quad([p(rx0, ry1, zE), p(rx1, ry1, zE), p(x1, mass.y, zR), p(x0, mass.y, zR)], roof);
    quad([p(x0, y0, zE), p(x0, y1, zE), p(x0, mass.y, zR)], gableShade);
    quad([p(x1, y1, zE), p(x1, y0, zE), p(x1, mass.y, zR)], gable);
  }
}

/// Low roof plane joining the GPO gable to its east lobby portico.
void _paintGpoLobbyRoof(SiteFacadeContext ctx, _Mass mass) {
  final xE = mass.x + mass.w / 2;
  final half = math.min(mass.d * 0.28, 16.0);
  final y0 = mass.y - half, y1 = mass.y + half;
  final zLow = (mass.h * 0.46 + 1.5).clamp(6.0, mass.h - 1.5);
  final plane = [
    ctx.project(Offset(xE, y1), mass.h),
    ctx.project(Offset(xE, y0), mass.h),
    ctx.project(Offset(xE + 5.2, y0), zLow),
    ctx.project(Offset(xE + 5.2, y1), zLow),
  ];
  ctx.canvas.drawPath(Path()..addPolygon(plane, true), Paint()..color = ctx.style.roof);
  final fascia = [
    ctx.project(Offset(xE + 5.2, y0), zLow),
    ctx.project(Offset(xE + 5.2, y1), zLow),
    ctx.project(Offset(xE + 5.2, y1), zLow - 1.1),
    ctx.project(Offset(xE + 5.2, y0), zLow - 1.1),
  ];
  ctx.canvas.drawPath(Path()..addPolygon(fascia, true), Paint()..color = ctx.style.accent);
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
  required Color bottom,
  required Color top,
}) {
  final lower = _corners(x, y, w, d);
  final ridgeAlongX = w >= d;
  final upper = _corners(
    x,
    y,
    ridgeAlongX ? math.max(0.6, w * 0.06) : 0.6,
    ridgeAlongX ? 0.6 : math.max(0.6, d * 0.06),
  );
  final z1 = z0 + peak;
  // Eave plane first: sloped faces are culled by winding, and without this
  // fill the roof looks transparent from some camera angles.
  ctx.canvas.drawPath(
    Path()..addPolygon(lower.map((p) => ctx.project(p, z0)).toList(), true),
    Paint()..color = bottom,
  );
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
  // Urutan tepi sama dengan _visibleFaces (selatan, timur, utara, barat) agar
  // winding-nya konsisten: hanya dinding yang menghadap kamera yang digambar.
  final edges = <(Offset, Offset)>[
    (corners[3], corners[2]), // selatan
    (corners[2], corners[1]), // timur
    (corners[1], corners[0]), // utara
    (corners[0], corners[3]), // barat
  ];
  for (var i = 0; i < edges.length; i++) {
    final (a, b) = edges[i];
    final pts = [
      ctx.project(a, z0),
      ctx.project(b, z0),
      ctx.project(b, z1),
      ctx.project(a, z1),
    ];
    if (_area(pts) >= -0.01) continue;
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
    if (style == 'guard' && face.index == 0) {
      // Papan nama biru di atas pintu; teks tidak terbaca di skala pos.
      _faceBand(ctx, face, 0.54, 0.78, mass.h * 0.76, mass.h * 0.9,
          ctx.style.accent);
      // Bangku rendah di bawah jendela.
      _faceBand(ctx, face, 0.14, 0.46, 0, 2.2, ctx.style.wall);
    }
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

  // Museum, gudang utara, Gedung 3, dan kantin tidak punya kanopi di bangunan asli.
  final noCanopy = const {'MUSEUM', 'GUDANG_1', 'GUDANG_2', 'GEDUNG_3', 'KANTIN'}.contains(building.id);
  if (!noCanopy) {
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

final Map<String, TextPainter> _centeredTextCache = {};

void _centeredText(
  SiteFacadeContext ctx,
  String text,
  Offset anchor,
  Color color,
  double fontSize,
) {
  final cacheKey = '$text|$fontSize|${color.toARGB32()}';
  var painter = _centeredTextCache[cacheKey];
  if (painter == null) {
    if (_centeredTextCache.length > 300) _centeredTextCache.clear();
    painter = TextPainter(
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
    _centeredTextCache[cacheKey] = painter;
  }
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
