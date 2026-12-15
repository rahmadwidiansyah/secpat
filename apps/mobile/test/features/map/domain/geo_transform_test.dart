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
      (-27.6, 40.7, -7.0390508, 110.4873422), // STUDIO
      (-107.1, 157.1, -7.0394885, 110.4870319), // GPO
      (8.0, -61.6, -7.0386695, 110.4874843), // MUSEUM
      (78.4, -87.7, -7.0385662, 110.4877544), // BADMINTON
      (49.5, 41.8, -7.0390474, 110.4876362), // TENIS
      (-94.1, 51, -7.0390816, 110.4870879), // TOWER
      (-14, 247, -7.0398115, 110.4873814), // CP-POS-UTAMA
      (-68.1, 226.8, -7.0397422, 110.4871763), // CP-MUSHOLA
      (-107.1, 157.1, -7.0394885, 110.4870319), // CP-GPO-LOBBY
      (-141.1, 64.9, -7.0391512, 110.4869079), // CP-KANTIN
      (-27.6, 40.7, -7.0390508, 110.4873422), // CP-STD-LOBBY
      (8.0, -61.6, -7.0386695, 110.4874843), // CP-MUSEUM
      (78.4, -87.7, -7.0385662, 110.4877544), // CP-GOR-INDOOR
      (49.5, 41.8, -7.0390474, 110.4876362), // CP-TENIS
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
