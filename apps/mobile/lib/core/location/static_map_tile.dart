import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mengambil satu tile citra satelit Esri untuk thumbnail geotag dan
/// menyimpannya di cache lokal. Seluruh kompleks TVRI berada dalam satu tile zoom 16, jadi
/// setelah sekali online thumbnail tetap tersedia saat offline.
class StaticMapTile {
  StaticMapTile({
    Dio? dio,
    Future<SharedPreferences> Function()? prefs,
    int zoom = 16,
  })  : _dio = dio ?? Dio(),
        _prefs = prefs ?? SharedPreferences.getInstance,
        _zoom = zoom;

  final Dio _dio;
  final Future<SharedPreferences> Function() _prefs;
  final int _zoom;

  Future<List<int>?> bytesFor(double latitude, double longitude) async {
    final x = _tileX(longitude, _zoom);
    final y = _tileY(latitude, _zoom);
    final key = 'map_tile_esri_${_zoom}_${x}_$y';
    final prefs = await _prefs();
    final cached = prefs.getString(key);
    if (cached != null) return base64Decode(cached);

    try {
      final response = await _dio.get<List<int>>(
        'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/$_zoom/$y/$x',
        options: Options(
          headers: {'User-Agent': 'TVRI Security/0.1 (TVRI Jateng patrol app)'},
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(seconds: 4),
          sendTimeout: const Duration(seconds: 4),
        ),
      );
      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) return null;
      await prefs.setString(key, base64Encode(bytes));
      return bytes;
    } catch (_) {
      return null;
    }
  }

  /// Posisi koordinat di dalam tile (0..1) agar pin tepat di lokasi, bukan
  /// selalu di tengah tile.
  static Offset pinFraction(double latitude, double longitude, {int zoom = 16}) {
    final scale = 256 * (1 << zoom);
    final worldX = (longitude + 180) / 360 * scale;
    final rad = latitude * math.pi / 180;
    final worldY = (1 - math.log(math.tan(rad) + 1 / math.cos(rad)) / math.pi) /
        2 *
        scale;
    return Offset((worldX % 256) / 256, (worldY % 256) / 256);
  }

  static int _tileX(double longitude, int zoom) =>
      ((longitude + 180) / 360 * (1 << zoom)).floor();

  static int _tileY(double latitude, int zoom) {
    final rad = latitude * math.pi / 180;
    final n = (1 - math.log(math.tan(rad) + 1 / math.cos(rad)) / math.pi) / 2;
    return (n * (1 << zoom)).floor();
  }
}
