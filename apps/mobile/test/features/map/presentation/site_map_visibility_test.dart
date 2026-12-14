import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/features/map/data/satellite_tile_loader.dart';
import 'package:secpat_mobile/features/map/domain/map_models.dart';
import 'package:secpat_mobile/features/map/domain/site_layout.dart';
import 'package:secpat_mobile/features/map/presentation/site_map_painter.dart';

const Size _size = Size(360, 780);

Future<SiteLayout> _layout() async {
  final raw = await rootBundle.loadString('assets/map/tvri_jateng_site.json');
  return SiteLayout.parse(raw);
}

MapSnapshot _withIncident(SiteLayout layout) => MapSnapshot(
      layout: layout,
      placements: const [
        MapPlacement(
          type: MapMarkerType.incident,
          id: 'inc-1',
          label: 'Insiden uji',
          plan: Offset(0, 0),
          source: PlacementSource.anchor,
          isUrgent: true,
        ),
      ],
    );

Future<SatelliteTile> _flatTile() async {
  final recorder = PictureRecorder();
  Canvas(recorder).drawRect(
    const Rect.fromLTWH(0, 0, 8, 8),
    Paint()..color = const Color(0xFF6B7F5A),
  );
  final image = await recorder.endRecording().toImage(8, 8);

  return SatelliteTile(
    topLeft: const Offset(-400, -400),
    topRight: const Offset(400, -400),
    bottomLeft: const Offset(-400, 400),
    image: image,
  );
}

Future<({int red, int blue})> _count(SiteMapPainter painter) async {
  final recorder = PictureRecorder();
  painter.paint(Canvas(recorder), _size);
  final image = await recorder.endRecording().toImage(
        _size.width.toInt(),
        _size.height.toInt(),
      );
  final bytes = (await image.toByteData(format: ImageByteFormat.rawRgba))!
      .buffer
      .asUint8List();

  var red = 0;
  var blue = 0;
  for (var i = 0; i + 3 < bytes.length; i += 4) {
    final r = bytes[i], g = bytes[i + 1], b = bytes[i + 2];
    if (r > 150 && r > g + 60 && r > b + 60) red++;
    if (b > 150 && b > r + 40 && g < 170) blue++;
  }

  return (red: red, blue: blue);
}

SiteMapPainter _painter(
  MapSnapshot snapshot, {
  List<SatelliteTile> tiles = const [],
  bool showSatellite = false,
  bool showDesignOverlay = true,
  bool showMarkers = true,
}) =>
    SiteMapPainter(
      snapshot: snapshot,
      camera: const MapCamera(yaw: 0, pitch: 1.54, zoom: 1),
      palette: MapPalette.fromGlass(GlassColors.dark, isDark: true),
      satelliteTiles: tiles,
      showSatellite: showSatellite,
      showDesignOverlay: showDesignOverlay,
      showMarkers: showMarkers,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('titik insiden hilang saat penanda disembunyikan', () async {
    final snapshot = _withIncident(await _layout());

    final shown = (await _count(_painter(snapshot))).red;
    final hidden = (await _count(_painter(snapshot, showMarkers: false))).red;

    // Titik insiden menambah area merah yang jelas; sisa merah berasal dari
    // elemen peta lain sehingga tidak boleh diharapkan nol.
    expect(shown - hidden, greaterThan(100));
  });

  test('skema di atas citra bisa disembunyikan', () async {
    final snapshot = MapSnapshot(layout: await _layout());
    final tiles = [await _flatTile()];

    expect(
      (await _count(_painter(snapshot, tiles: tiles, showSatellite: true))).blue,
      greaterThan(0),
    );
    expect(
      (await _count(_painter(
        snapshot,
        tiles: tiles,
        showSatellite: true,
        showDesignOverlay: false,
      )))
          .blue,
      0,
    );
  });
}
