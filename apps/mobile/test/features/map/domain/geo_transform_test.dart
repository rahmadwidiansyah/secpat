import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/map/domain/site_layout.dart';

const _geo = GeoTransform(
  lat0: -7.0388978,
  latPerX: 9.7144e-8,
  latPerY: -3.69379e-6,
  lng0: 110.487450,
  lngPerX: 3.81368e-6,
  lngPerY: -6.14977e-8,
);

double _metres(double lat1, double lng1, double lat2, double lng2) {
  const mPerLat = 111320.0;
  final dx = (lng2 - lng1) * mPerLat * 0.9907;
  final dy = (lat2 - lat1) * mPerLat;
  return math.sqrt(dx * dx + dy * dy);
}

void main() {
  test('semua anchor desain berada dalam 12 m dari posisi rencana', () {
    const anchors = <(double, double, double, double)>[
      (-15, 22, -7.03902, 110.48735), // STUDIO
      (-126, 160, -7.03950, 110.48696), // GPO
      (14, -102, -7.03855, 110.48748), // MUSEUM
      (96, -110, -7.038482, 110.487823), // BADMINTON
      (92, 20, -7.03901, 110.48782), // TENIS
      (-88, 34, -7.03906, 110.48712), // TOWER
      (-4, 250, -7.03985, 110.48742), // CP-POS-UTAMA
      (-74, 246, -7.03978, 110.48718), // CP-MUSHOLA
      (-106.5, 166, -7.03952, 110.48703), // CP-GPO-LOBBY
      (-182, 44, -7.03908, 110.48681), // CP-KANTIN
      (-15, 82, -7.03920, 110.48739), // CP-STD-LOBBY
      (14, -102, -7.03855, 110.48748), // CP-MUSEUM
      (96, -110, -7.038482, 110.487823), // CP-GOR-INDOOR
      (92, 20, -7.03901, 110.48782), // CP-TENIS
    ];

    for (final (x, y, lat, lng) in anchors) {
      final g = _geo.geoFromPlan(Offset(x, y));
      expect(
        _metres(g.latitude, g.longitude, lat, lng),
        lessThan(12.0),
        reason: 'anchor ($x,$y)',
      );
    }
  });

  test('planFromGeo membalik geoFromPlan', () {
    for (final p in const [
      Offset(-182, 44),
      Offset.zero,
      Offset(96, -110),
    ]) {
      final g = _geo.geoFromPlan(p);
      final back = _geo.planFromGeo(
        latitude: g.latitude,
        longitude: g.longitude,
      );
      expect(back.dx, closeTo(p.dx, 0.01));
      expect(back.dy, closeTo(p.dy, 0.01));
    }
  });

  test('transformasi degenerat ditolak', () {
    expect(
      () => const GeoTransform(
        lat0: 1,
        latPerX: 0,
        latPerY: 0,
        lng0: 1,
        lngPerX: 0,
        lngPerY: 0,
      ).planFromGeo(latitude: 1, longitude: 1),
      throwsStateError,
    );
  });
}
