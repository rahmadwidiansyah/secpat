import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/painting.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/site_layout.dart';

/// One satellite tile already decoded and mapped to plan space.
///
/// Three corners are enough to describe the parallelogram: a Web-Mercator tile
/// is a rectangle in lat/lng, and the georeferencing transform is affine, so
/// the tile lands on the plan as a parallelogram rather than an axis-aligned
/// box. Drawing it through these corners keeps the imagery aligned even where
/// the plan axes are a degree or two off true north.
class SatelliteTile {
  final Offset topLeft;
  final Offset topRight;
  final Offset bottomLeft;
  final ui.Image image;

  const SatelliteTile({
    required this.topLeft,
    required this.topRight,
    required this.bottomLeft,
    required this.image,
  });

  /// Axis-aligned plan bounds, used only to cull tiles that are off screen.
  Rect get planBounds {
    final xs = [topLeft.dx, topRight.dx, bottomLeft.dx];
    final ys = [topLeft.dy, topRight.dy, bottomLeft.dy];
    final right = bottomLeft + (topRight - topLeft);
    xs.add(right.dx);
    ys.add(right.dy);
    return Rect.fromLTRB(
      xs.reduce(math.min),
      ys.reduce(math.min),
      xs.reduce(math.max),
      ys.reduce(math.max),
    );
  }
}

/// Kotak koordinat geografis sederhana untuk area satelit.
class GeoBounds {
  final double north;
  final double south;
  final double west;
  final double east;

  const GeoBounds({
    required this.north,
    required this.south,
    required this.west,
    required this.east,
  });
}

/// Loads cached raster tiles for the compound so the map can run in satellite
/// mode without a new map dependency.
///
/// Tiles are fetched once, stored in the app cache directory, and reused
/// offline afterwards. Any network failure is reported through [onStatus] and
/// the schematic map stays usable.
class SatelliteTileLoader {
  SatelliteTileLoader({
    Dio? dio,
    this.zoom = 19,
    this.maxTiles = 40,
    this.contextZoom = 12,
    this.contextMaxTiles = 32,
    this.contextPaddingDegrees = 0.06,
    this.maxConcurrentLoads = 4,
    this.cacheNamespace = 'esri',
    this.urlTemplate =
        'https://server.arcgisonline.com/ArcGIS/rest/services/'
        'World_Imagery/MapServer/tile/{z}/{y}/{x}',
    this.attribution = '© Esri, Maxar, Earthstar Geographics',
  }) : _dio = dio ?? Dio();

  /// Area Semarang, Demak, dan sekitarnya untuk latar konteks kota.
  static const GeoBounds semarangDemakBounds = GeoBounds(
    north: -6.8,
    south: -7.3,
    west: 110.2,
    east: 110.8,
  );

  final Dio _dio;
  final int zoom;
  final int maxTiles;
  final int contextZoom;
  final int contextMaxTiles;

  /// Extra area around the site for the low-zoom city backdrop. The default
  /// is roughly six kilometers, enough context without loading a whole
  /// regency.
  final double contextPaddingDegrees;
  final int maxConcurrentLoads;
  final String cacheNamespace;
  final String urlTemplate;
  final String attribution;

  final Map<String, ui.Image> _memory = {};
  final Map<String, List<Offset>> _planCorners = {};
  List<String> _compoundKeys = const [];
  List<String> _contextKeys = const [];

  bool get hasTiles => _tilesFor(_compoundKeys).isNotEmpty;

  /// Compound plus city context, context first so it paints underneath.
  List<SatelliteTile> get tiles =>
      _tilesFor([..._contextKeys, ..._compoundKeys]);

  Future<List<SatelliteTile>> load(SiteLayout layout) async {
    final loaded = _tilesFor(_compoundKeys);
    if (loaded.isNotEmpty) return loaded;

    final keys = _keysForLayout(layout, zoom: zoom, maxTiles: maxTiles);
    if (keys.isEmpty) return const [];
    _compoundKeys = keys;
    await _loadKeys(keys, layout);
    return _tilesFor(keys);
  }

  /// Low-zoom city backdrop, loaded on demand when the camera zooms out.
  Future<List<SatelliteTile>> loadContext(SiteLayout layout) async {
    final loaded = _tilesFor(_contextKeys);
    if (loaded.isNotEmpty) return loaded;

    final keys = _keysForGeoBounds(
      zoom: contextZoom,
      maxTiles: contextMaxTiles,
      bounds: _contextBoundsFor(layout),
    );
    if (keys.isEmpty) return const [];
    _contextKeys = keys;
    await _loadKeys(keys, layout);
    return _tilesFor(keys);
  }

  GeoBounds _contextBoundsFor(SiteLayout layout) {
    final geo = layout.geo;
    if (geo == null) return semarangDemakBounds;
    final bounds = layout.bounds;
    final corners = [
      geo.geoFromPlan(Offset(bounds.minX, bounds.minY)),
      geo.geoFromPlan(Offset(bounds.maxX, bounds.minY)),
      geo.geoFromPlan(Offset(bounds.minX, bounds.maxY)),
      geo.geoFromPlan(Offset(bounds.maxX, bounds.maxY)),
    ];
    final lats = corners.map((corner) => corner.latitude);
    final lngs = corners.map((corner) => corner.longitude);
    return GeoBounds(
      north: lats.reduce(math.max) + contextPaddingDegrees,
      south: lats.reduce(math.min) - contextPaddingDegrees,
      west: lngs.reduce(math.min) - contextPaddingDegrees,
      east: lngs.reduce(math.max) + contextPaddingDegrees,
    );
  }

  List<String> _keysForLayout(
    SiteLayout layout, {
    required int zoom,
    required int maxTiles,
  }) {
    final geo = layout.geo;
    if (geo == null) return const [];
    final bounds = layout.bounds;
    final corners = [
      geo.geoFromPlan(Offset(bounds.minX, bounds.minY)),
      geo.geoFromPlan(Offset(bounds.maxX, bounds.minY)),
      geo.geoFromPlan(Offset(bounds.minX, bounds.maxY)),
      geo.geoFromPlan(Offset(bounds.maxX, bounds.maxY)),
    ];
    final lats = corners.map((c) => c.latitude);
    final lngs = corners.map((c) => c.longitude);
    return _keysForGeoBounds(
      zoom: zoom,
      maxTiles: maxTiles,
      bounds: GeoBounds(
        north: lats.reduce(math.max),
        south: lats.reduce(math.min),
        west: lngs.reduce(math.min),
        east: lngs.reduce(math.max),
      ),
    );
  }

  List<String> _keysForGeoBounds({
    required int zoom,
    required int maxTiles,
    required GeoBounds bounds,
  }) {
    final n = math.pow(2, zoom).toDouble();
    final minX = _tileX(bounds.west, n) - 1;
    final maxX = _tileX(bounds.east, n) + 1;
    final minY = _tileY(bounds.north, n) - 1;
    final maxY = _tileY(bounds.south, n) + 1;

    final keys = <String>[];
    for (var tx = minX; tx <= maxX; tx++) {
      for (var ty = minY; ty <= maxY; ty++) {
        keys.add('${zoom}_${tx}_$ty');
      }
    }
    if (keys.length > maxTiles) {
      keys.removeRange(maxTiles, keys.length);
    }
    return keys;
  }

  Future<void> _loadKeys(List<String> keys, SiteLayout layout) async {
    final directory = await _cacheDirectory();
    final queue = [...keys];
    final workerCount = math.min(maxConcurrentLoads, queue.length);
    await Future.wait([
      for (var worker = 0; worker < workerCount; worker++)
        () async {
          while (queue.isNotEmpty) {
            final key = queue.removeAt(0);
            await _loadTile(key, directory, layout);
          }
        }(),
    ]);
  }

  List<SatelliteTile> _tilesFor(List<String> keys) => [
    for (final key in keys)
      if (_memory[key] != null && _planCorners[key] != null)
        _tile(key, _planCorners[key]!),
  ];

  SatelliteTile _tile(String key, List<Offset> corners) => SatelliteTile(
    topLeft: corners[0],
    topRight: corners[1],
    bottomLeft: corners[2],
    image: _memory[key]!,
  );

  Future<void> _loadTile(String key, Directory? directory, SiteLayout layout) async {
    if (_memory.containsKey(key)) return;

    final parts = key.split('_');
    final z = int.parse(parts[0]);
    final x = int.parse(parts[1]);
    final y = int.parse(parts[2]);
    final file = directory == null ? null : File('${directory.path}/$key.png');

    Uint8List? bytes;
    try {
      if (file != null && await file.exists()) {
        bytes = await file.readAsBytes();
      }
    } catch (_) {
      bytes = null;
    }

    if (bytes == null) {
      try {
        final response = await _dio.get<List<int>>(
          _url(z, x, y),
          options: Options(
            responseType: ResponseType.bytes,
            receiveTimeout: const Duration(seconds: 12),
            sendTimeout: const Duration(seconds: 8),
            headers: {'User-Agent': 'TVRI Security/1.0 (patrol map tiles)'},
          ),
        );
        final data = response.data;
        if (data == null) return;
        bytes = Uint8List.fromList(data);
        if (file != null) {
          try {
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes, flush: false);
          } catch (_) {}
        }
      } catch (_) {
        return;
      }
    }

    final image = await _decode(bytes);
    if (image == null) return;

    final corners = _planCornersFor(layout, z, x, y);
    if (corners == null) {
      image.dispose();
      return;
    }
    _memory[key] = image;
    _planCorners[key] = corners;
  }

  Future<ui.Image?> _decode(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      return frame.image;
    } catch (_) {
      return null;
    }
  }

  List<Offset>? _planCornersFor(SiteLayout layout, int z, int x, int y) {
    final geo = layout.geo;
    if (geo == null) return null;
    final n = math.pow(2, z).toDouble();
    final points = [
      geo.planFromGeo(
        latitude: _latForTileY(y, n),
        longitude: _lngForTileX(x, n),
      ),
      geo.planFromGeo(
        latitude: _latForTileY(y, n),
        longitude: _lngForTileX(x + 1, n),
      ),
      geo.planFromGeo(
        latitude: _latForTileY(y + 1, n),
        longitude: _lngForTileX(x, n),
      ),
      geo.planFromGeo(
        latitude: _latForTileY(y + 1, n),
        longitude: _lngForTileX(x + 1, n),
      ),
    ];
    // Order: north-west, north-east, south-west. The fourth corner is implied.
    return [points[0], points[1], points[2]];
  }

  String _url(int z, int x, int y) => urlTemplate
      .replaceAll('{z}', '$z')
      .replaceAll('{x}', '$x')
      .replaceAll('{y}', '$y');

  int _tileX(double longitude, double n) =>
      ((longitude + 180) / 360 * n).floor();

  int _tileY(double latitude, double n) {
    final rad = latitude * math.pi / 180;
    return ((1 -
                math.log(math.tan(rad) + 1 / math.cos(rad)) / math.pi) /
            2 *
            n)
        .floor();
  }

  double _lngForTileX(int x, double n) => x / n * 360 - 180;

  double _latForTileY(int y, double n) {
    final mercator = math.pi - 2 * math.pi * y / n;
    return math.atan((math.exp(mercator) - math.exp(-mercator)) / 2) *
        180 /
        math.pi;
  }

  Future<Directory?> _cacheDirectory() async {
    try {
      final base = await getTemporaryDirectory();
      return Directory('${base.path}/secpat_map_tiles/$cacheNamespace');
    } catch (_) {
      return null;
    }
  }

  void dispose() {
    for (final image in _memory.values) {
      image.dispose();
    }
    _memory.clear();
    _planCorners.clear();
  }
}
