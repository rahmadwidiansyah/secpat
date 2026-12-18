import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Reverse geocoding dengan cache lokal.
///
/// Koordinat dibulatkan 4 desimal (~11 m), jadi tiap bangunan punya entri
/// cache sendiri. Saat offline, alamat terakhir yang tersimpan tetap dipakai.
class ReverseGeocoder {
  ReverseGeocoder({
    Dio? dio,
    Future<SharedPreferences> Function()? prefs,
    Future<String?> Function(double latitude, double longitude)? lookup,
    DateTime Function()? now,
  })  : _dio = dio ?? Dio(),
        _prefs = prefs ?? SharedPreferences.getInstance,
        _lookup = lookup,
        _now = now ?? DateTime.now;

  static const cacheTtl = Duration(days: 30);

  final Dio _dio;
  final Future<SharedPreferences> Function() _prefs;
  final Future<String?> Function(double latitude, double longitude)? _lookup;
  final DateTime Function() _now;

  Future<String?> addressFor(double latitude, double longitude) async {
    final key = _key(latitude, longitude);
    final prefs = await _prefs();
    final cached = prefs.getString('geocode_v4_$key');
    final cachedAt = prefs.getInt('geocode_at_v4_$key');
    final fresh = cached != null &&
        cachedAt != null &&
        _now().difference(DateTime.fromMillisecondsSinceEpoch(cachedAt)) <
            cacheTtl;
    if (fresh) return cached;

    final resolved = await (_lookup?.call(latitude, longitude) ??
        _fetch(latitude, longitude));
    if (resolved != null && resolved.isNotEmpty) {
      await prefs.setString('geocode_v4_$key', resolved);
      await prefs.setInt('geocode_at_v4_$key', _now().millisecondsSinceEpoch);
      return resolved;
    }

    // Lookup gagal (offline/kuota): alamat lama masih lebih baik daripada kosong.
    return cached;
  }

  Future<String?> _fetch(double latitude, double longitude) async {
    try {
      final response = await _dio.get(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'format': 'jsonv2',
          'lat': latitude,
          'lon': longitude,
          'accept-language': 'id',
          'addressdetails': 1,
          // Zoom 18 = tingkat bangunan, detail alamat paling rinci.
          'zoom': 18,
        },
        options: Options(
          // Kebijakan Nominatim mewajibkan identitas aplikasi yang jelas.
          headers: {'User-Agent': 'TVRI Security/0.1 (TVRI Jateng patrol app)'},
          sendTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ),
      );
      final data = response.data;
      if (data is Map) {
        final map = Map<String, dynamic>.from(data);
        final full = formatNominatimAddress(map);
        if (full == null) return null;
        final region = formatNominatimRegion(map);
        return region == null ? full : '$region\n$full';
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // 4 desimal (~11 m) agar tiap bangunan mendapat alamat sendiri, bukan
  // berbagi satu alamat untuk seluruh kompleks.
  static String _key(double latitude, double longitude) =>
      '${latitude.toStringAsFixed(4)}_${longitude.toStringAsFixed(4)}';
}

/// Baris region untuk header stempel, mis. "Kecamatan Mranggen, Jawa Tengah,
/// Indonesia". Cache menyimpan region dan alamat dipisah baris baru.
String? formatNominatimRegion(Map<String, dynamic> data) {
  final raw = data['address'];
  if (raw is! Map) return null;

  final a = {
    for (final entry in raw.entries)
      entry.key.toString(): entry.value?.toString() ?? '',
  };
  String? pick(List<String> keys) {
    for (final key in keys) {
      final value = a[key];
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  final district = pick(['city_district', 'district', 'municipality', 'suburb']);
  final state = pick(['state']);
  final country = pick(['country']);
  final region = [
    if (district != null) 'Kecamatan $district',
    ?state,
    ?country,
  ].join(', ');

  return region.isEmpty ? null : region;
}

/// Menyusun alamat gaya Indonesia dari respons Nominatim
/// (`road No.X, kelurahan, kecamatan, kabupaten/kota, provinsi kode pos, negara`)
/// alih-alih `display_name` yang urutannya membingungkan.
String? formatNominatimAddress(Map<String, dynamic> data) {
  final raw = data['address'];
  final fallback = data['display_name']?.toString();
  if (raw is! Map) return fallback;

  final a = {
    for (final entry in raw.entries)
      entry.key.toString(): entry.value?.toString() ?? '',
  };
  String? pick(List<String> keys) {
    for (final key in keys) {
      final value = a[key];
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  final parts = <String>[];
  final road = pick(['road']);
  final number = pick(['house_number']);
  if (road != null) parts.add(number == null ? road : '$road No.$number');
  for (final key in [
    'neighbourhood',
    'quarter',
    'residential',
    'city_block',
    'hamlet',
    'village',
    'suburb',
  ]) {
    final value = a[key];
    if (value != null && value.isNotEmpty) parts.add(value);
  }
  final district = pick(['city_district', 'district', 'municipality']);
  if (district != null) parts.add('Kec. $district');
  final city = pick(['city', 'town', 'municipality', 'county']);
  if (city != null) parts.add(city);
  final stateDistrict = pick(['state_district']);
  if (stateDistrict != null) parts.add(stateDistrict);
  final state = pick(['state']);
  final postcode = pick(['postcode']);
  if (state != null) parts.add(postcode == null ? state : '$state $postcode');
  final country = pick(['country']);
  if (country != null) parts.add(country);

  final unique = <String>[];
  for (final part in parts) {
    if (!unique.contains(part)) unique.add(part);
  }
  return unique.isEmpty ? fallback : unique.join(', ');
}
