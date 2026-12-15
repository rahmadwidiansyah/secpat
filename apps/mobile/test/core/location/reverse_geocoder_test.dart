import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/location/reverse_geocoder.dart';
import 'package:secpat_mobile/core/location/static_map_tile.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('lookup pertama di-cache dan dipakai ulang', () async {
    var calls = 0;
    final geocoder = ReverseGeocoder(
      lookup: (latitude, longitude) async {
        calls++;
        return 'Kompleks TVRI Jateng, Semarang';
      },
    );

    expect(await geocoder.addressFor(-7.05, 110.4), contains('TVRI'));
    // Koordinat berbeda < 11 m memakai entri cache yang sama.
    expect(await geocoder.addressFor(-7.04999, 110.40001), contains('TVRI'));
    expect(calls, 1);
  });

  test('offline memakai cache lama walau sudah kedaluwarsa', () async {
    final start = DateTime(2026, 1, 1);
    final online = ReverseGeocoder(
      now: () => start,
      lookup: (latitude, longitude) async => 'Kompleks TVRI Jateng',
    );
    await online.addressFor(-7.05, 110.4);

    final offline = ReverseGeocoder(
      now: () => start.add(const Duration(days: 60)),
      lookup: (latitude, longitude) async => null,
    );
    expect(await offline.addressFor(-7.05, 110.4), 'Kompleks TVRI Jateng');
  });

  test('gagal tanpa cache mengembalikan null', () async {
    final geocoder = ReverseGeocoder(
      lookup: (latitude, longitude) async => null,
    );
    expect(await geocoder.addressFor(-7.05, 110.4), isNull);
  });

  test('pin peta mengikuti koordinat di dalam tile', () {
    final a = StaticMapTile.pinFraction(-7.05, 110.4);
    final b = StaticMapTile.pinFraction(-7.05, 110.401);

    expect(a.dx, inInclusiveRange(0, 1));
    expect(a.dy, inInclusiveRange(0, 1));
    expect(b.dx, greaterThan(a.dx));
  });

  test('alamat Nominatim disusun gaya Indonesia', () {
    final address = formatNominatimAddress({
      'display_name': 'Pilang, Mranggen, Demak, Jawa Tengah, Indonesia',
      'address': {
        'house_number': '61',
        'road': 'Gg. Gading Mas',
        'neighbourhood': 'Pilang',
        'village': 'Batusari',
        'city_district': 'Mranggen',
        'county': 'Kabupaten Demak',
        'state': 'Jawa Tengah',
        'postcode': '59567',
        'country': 'Indonesia',
      },
    });

    expect(
      address,
      'Gg. Gading Mas No.61, Pilang, Batusari, Kec. Mranggen, '
      'Kabupaten Demak, Jawa Tengah 59567, Indonesia',
    );
  });
}
