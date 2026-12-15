import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

/// A site plan expressed in local plan units (the design's ~0.45 m unit).
///
/// The asset is a *schematic of one known compound*, so it carries the affine
/// georeference that maps its plan space to real coordinates. The auto
/// schematic has no georeference: `geo` is null and GPS placement is skipped.
class SiteLayout {
  final String id;
  final String title;
  final String subtitle;
  final GeoTransform? geo;
  final PlanBounds bounds;
  final List<SiteBuilding> buildings;
  final SiteTower? tower;
  final List<List<Offset>> plazas;
  final List<List<Offset>> roads;
  final Offset? flag;
  final List<CheckpointAnchor> checkpointAnchors;
  final bool isSchematic;

  const SiteLayout({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.bounds,
    this.geo,
    this.buildings = const [],
    this.tower,
    this.plazas = const [],
    this.roads = const [],
    this.flag,
    this.checkpointAnchors = const [],
    this.isSchematic = false,
  });

  static SiteLayout parse(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Layout harus berupa objek JSON.');
    }
    return SiteLayout.fromJson(decoded);
  }

  factory SiteLayout.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString();
    final title = json['title']?.toString();
    final boundsJson = json['bounds'];
    if (id == null || id.isEmpty || title == null || title.isEmpty || boundsJson is! Map) {
      throw const FormatException('Layout butuh id, title, dan bounds.');
    }

    final geoJson = json['geo'];
    final towerJson = json['tower'];
    final flagJson = json['flag'];

    return SiteLayout(
      id: id,
      title: title,
      subtitle: json['subtitle']?.toString() ?? '',
      geo: geoJson is Map<String, dynamic> ? GeoTransform.fromJson(geoJson) : null,
      bounds: PlanBounds.fromJson(boundsJson.cast<String, dynamic>()),
      buildings: _list(json['buildings'])
          .whereType<Map>()
          .map((raw) => SiteBuilding.fromJson(raw.cast<String, dynamic>()))
          .toList(growable: false),
      tower: towerJson is Map<String, dynamic> ? SiteTower.fromJson(towerJson) : null,
      plazas: _polygons(json['plazas']),
      roads: _polygons(json['roads']),
      flag: flagJson is Map<String, dynamic>
          ? Offset(_number(flagJson['x']), _number(flagJson['y']))
          : null,
      checkpointAnchors: _list(json['checkpointAnchors'])
          .whereType<Map>()
          .map((raw) => CheckpointAnchor.fromJson(raw.cast<String, dynamic>()))
          .toList(growable: false),
      isSchematic: json['isSchematic'] == true,
    );
  }

  static List<dynamic> _list(dynamic value) => value is List ? value : const [];

  static List<List<Offset>> _polygons(dynamic value) {
    if (value is! List) return const [];
    return value
        .whereType<List>()
        .map((ring) => ring.whereType<List>().map((point) => _offset(point)).toList(growable: false))
        .toList(growable: false);
  }

  static Offset _offset(dynamic point) {
    final list = point as List;
    return Offset(_number(list[0]), _number(list[1]));
  }

  static double _number(dynamic value) {
    if (value is num) return value.toDouble();
    throw FormatException('Angka tidak valid: $value');
  }
}

/// Axis-aligned plan-space bounds of the compound.
class PlanBounds {
  final double minX;
  final double minY;
  final double maxX;
  final double maxY;

  const PlanBounds({
    required this.minX,
    required this.minY,
    required this.maxX,
    required this.maxY,
  });

  factory PlanBounds.fromJson(Map<String, dynamic> json) => PlanBounds(
        minX: SiteLayout._number(json['minX']),
        minY: SiteLayout._number(json['minY']),
        maxX: SiteLayout._number(json['maxX']),
        maxY: SiteLayout._number(json['maxY']),
      );

  bool contains(Offset point) =>
      point.dx >= minX &&
      point.dx <= maxX &&
      point.dy >= minY &&
      point.dy <= maxY;
}

/// Affine mapping between plan units and WGS84, fitted from the design anchors.
class GeoTransform {
  final double lat0;
  final double latPerX;
  final double latPerY;
  final double lng0;
  final double lngPerX;
  final double lngPerY;

  const GeoTransform({
    required this.lat0,
    required this.latPerX,
    required this.latPerY,
    required this.lng0,
    required this.lngPerX,
    required this.lngPerY,
  });

  factory GeoTransform.fromJson(Map<String, dynamic> json) => GeoTransform(
        lat0: SiteLayout._number(json['lat0']),
        latPerX: SiteLayout._number(json['latPerX']),
        latPerY: SiteLayout._number(json['latPerY']),
        lng0: SiteLayout._number(json['lng0']),
        lngPerX: SiteLayout._number(json['lngPerX']),
        lngPerY: SiteLayout._number(json['lngPerY']),
      );

  ({double latitude, double longitude}) geoFromPlan(Offset plan) => (
        latitude: lat0 + latPerX * plan.dx + latPerY * plan.dy,
        longitude: lng0 + lngPerX * plan.dx + lngPerY * plan.dy,
      );

  /// Inverse of [geoFromPlan]. Throws when the transform is degenerate.
  Offset planFromGeo({required double latitude, required double longitude}) {
    final det = latPerX * lngPerY - latPerY * lngPerX;
    if (det.abs() < 1e-18) {
      throw StateError('Georeferensi layout degenerat.');
    }
    final dLat = latitude - lat0;
    final dLng = longitude - lng0;
    return Offset(
      (dLat * lngPerY - latPerY * dLng) / det,
      (latPerX * dLng - dLat * lngPerX) / det,
    );
  }
}

/// A rectangular building footprint extruded to [h] plan units.
class SiteBuilding {
  final String id;
  final String name;
  final String sub;
  final String style;
  final double x;
  final double y;
  final double w;
  final double d;
  final double h;
  final double rotation;
  final List<String> aliases;
  final List<String> zones;
  final List<SitePart> parts;

  const SiteBuilding({
    required this.id,
    required this.name,
    this.sub = '',
    this.style = 'office',
    required this.x,
    required this.y,
    required this.w,
    required this.d,
    required this.h,
    this.rotation = 0,
    this.aliases = const [],
    this.zones = const [],
    this.parts = const [],
  });

  factory SiteBuilding.fromJson(Map<String, dynamic> json) => SiteBuilding(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        sub: json['sub']?.toString() ?? '',
        style: json['style']?.toString() ?? 'office',
        x: SiteLayout._number(json['x']),
        y: SiteLayout._number(json['y']),
        w: SiteLayout._number(json['w']),
        d: SiteLayout._number(json['d']),
        h: SiteLayout._number(json['h']),
        rotation: json['rotation'] == null
            ? 0
            : -SiteLayout._number(json['rotation']) * math.pi / 180,
        aliases: SiteLayout._list(json['aliases']).map((e) => e.toString()).toList(growable: false),
        zones: SiteLayout._list(json['zones']).map((e) => e.toString()).toList(growable: false),
        parts: SiteLayout._list(json['parts'])
            .whereType<Map>()
            .map((raw) => SitePart.fromJson(raw.cast<String, dynamic>()))
            .toList(growable: false),
      );

  Rect get footprint =>
      Rect.fromCenter(center: Offset(x, y), width: w, height: d);

  Offset get center => Offset(x, y);
}

/// A secondary mass of the same building, such as a front lobby wing.
///
/// Wings start at ground level and use the same facade as the main mass, so a
/// building reads as one shape instead of a polygon stuck onto another.
class SitePart {
  final double x;
  final double y;
  final double w;
  final double d;
  final double h;

  const SitePart({
    required this.x,
    required this.y,
    required this.w,
    required this.d,
    required this.h,
  });

  factory SitePart.fromJson(Map<String, dynamic> json) => SitePart(
        x: SiteLayout._number(json['x']),
        y: SiteLayout._number(json['y']),
        w: SiteLayout._number(json['w']),
        d: SiteLayout._number(json['d']),
        h: SiteLayout._number(json['h']),
      );

  Rect get footprint =>
      Rect.fromCenter(center: Offset(x, y), width: w, height: d);

  Offset get center => Offset(x, y);
}

class SiteTower {
  final double x;
  final double y;
  final double h;
  final String name;

  const SiteTower({
    required this.x,
    required this.y,
    required this.h,
    required this.name,
  });

  factory SiteTower.fromJson(Map<String, dynamic> json) => SiteTower(
        x: SiteLayout._number(json['x']),
        y: SiteLayout._number(json['y']),
        h: SiteLayout._number(json['h']),
        name: json['name']?.toString() ?? '',
      );
}

/// A named point on the plan used when a checkpoint has no GPS fix.
class CheckpointAnchor {
  final String code;
  final String name;
  final double x;
  final double y;

  const CheckpointAnchor({
    required this.code,
    required this.name,
    required this.x,
    required this.y,
  });

  factory CheckpointAnchor.fromJson(Map<String, dynamic> json) => CheckpointAnchor(
        code: json['code']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        x: SiteLayout._number(json['x']),
        y: SiteLayout._number(json['y']),
      );

  Offset get plan => Offset(x, y);
}

/// A building as known to SQLite, used to generate or score a layout.
class BuildingNode {
  final String id;
  final String name;
  final List<String> aliases;

  const BuildingNode({
    required this.id,
    required this.name,
    this.aliases = const [],
  });
}
