import 'dart:typed_data';
import 'dart:ui' show Offset;

import 'package:image/image.dart' as img;

/// Menempelkan strip geotag (judul, koordinat, akurasi, waktu) ke foto.
///
/// Hasilnya adalah berkas bukti yang di-hash, jadi informasi geotag ikut
/// terlindungi hash SHA-256. Bytes asli dikembalikan bila gambar gagal didekode.
Uint8List stampGeotag(
  Uint8List bytes, {
  required String title,
  required DateTime at,
  String? address,
  double? latitude,
  double? longitude,
  double? accuracyM,
  List<int>? mapTile,
  Offset? mapPin,
}) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return bytes;

  final image = img.bakeOrientation(decoded);
  final pad = (image.width * 0.02).round().clamp(6, 24);
  final fontSize = (image.width * 0.035).clamp(14, 48).round();
  final font = fontSize >= 40
      ? img.arial48
      : fontSize >= 20
          ? img.arial24
          : img.arial14;
  final lineHeight = fontSize + 8;

  final tile = mapTile == null || mapTile.isEmpty
      ? null
      : img.decodeImage(Uint8List.fromList(mapTile));
  final mapSize =
      tile == null ? 0 : (image.width * 0.16).clamp(56, 140).round();
  final textX = pad + (mapSize == 0 ? 0 : mapSize + pad);

  final addressLines = address?.split('\n') ?? const <String>[];
  final region = addressLines.length > 1 ? addressLines.first : null;
  final addressText = addressLines.isEmpty
      ? null
      : addressLines.sublist(addressLines.length > 1 ? 1 : 0).join(', ');

  final lines = <String>[
    title,
    if (addressText != null && addressText.trim().isNotEmpty)
      ..._wrap(
        addressText.trim(),
        _maxChars(image.width - (textX - pad), pad, fontSize),
      ),
    if (latitude != null && longitude != null)
      'Lat ${latitude.toStringAsFixed(6)}°  Long ${longitude.toStringAsFixed(6)}°'
          '${accuracyM != null ? '  ±${accuracyM.toStringAsFixed(0)} m' : ''}'
    else
      'GPS tidak tersedia',
    _formatStamp(at),
    if (tile != null) 'Note: TVRI Security · Peta © Esri',
  ];

  final headerFontSize = (fontSize * 1.35).round();
  final headerFont = headerFontSize >= 40
      ? img.arial48
      : headerFontSize >= 20
          ? img.arial24
          : img.arial14;
  final headerHeight = region == null ? 0 : headerFontSize + 8;

  final textHeight = headerHeight + lines.length * lineHeight;
  final contentHeight = textHeight > mapSize ? textHeight : mapSize;
  final boxHeight = contentHeight + pad * 2;
  final top = (image.height - boxHeight).clamp(0, image.height - 1);
  img.fillRect(
    image,
    x1: 0,
    y1: top,
    x2: image.width - 1,
    y2: image.height - 1,
    color: img.ColorRgba8(0, 0, 0, 150),
  );

  if (tile != null) {
    final thumbnail = img.copyResize(tile, width: mapSize, height: mapSize);
    img.compositeImage(image, thumbnail, dstX: pad, dstY: top + pad);
    // Pin lokasi di tengah thumbnail.
    final pin = mapPin ?? const Offset(0.5, 0.5);
    final cx = pad + (mapSize * pin.dx.clamp(0.05, 0.95)).round();
    final cy = top + pad + (mapSize * pin.dy.clamp(0.05, 0.95)).round();
    img.fillCircle(image,
        x: cx, y: cy, radius: (mapSize * 0.09).round().clamp(3, 12),
        color: img.ColorRgba8(220, 38, 38, 255));
    img.fillCircle(image,
        x: cx, y: cy, radius: (mapSize * 0.035).round().clamp(1, 5),
        color: img.ColorRgba8(255, 255, 255, 255));
  }

  var y = top + pad;
  if (region != null) {
    img.drawString(
      image,
      region,
      font: headerFont,
      x: textX,
      y: y,
      color: img.ColorRgba8(255, 255, 255, 255),
    );
    y += headerHeight;
  }
  for (final line in lines) {
    img.drawString(
      image,
      line,
      font: font,
      x: textX,
      y: y,
      color: img.ColorRgba8(255, 255, 255, 255),
    );
    y += lineHeight;
  }

  return img.encodeJpg(image, quality: 95);
}

/// Perkiraan jumlah karakter per baris dari lebar gambar dan ukuran font.
int _maxChars(int width, int pad, int fontSize) =>
    ((width - pad * 2) / (fontSize * 0.56)).floor().clamp(12, 120);

/// Membungkus alamat menjadi maksimal dua baris agar tidak menutupi foto.
List<String> _wrap(String text, int maxChars) {
  final words = text.split(RegExp(r'\s+'));
  final lines = <String>[];
  var current = '';
  for (final word in words) {
    final next = current.isEmpty ? word : '$current $word';
    if (next.length <= maxChars) {
      current = next;
      continue;
    }
    if (current.isNotEmpty) lines.add(current);
    current = word;
    if (lines.length == 1) break;
  }
  if (current.isNotEmpty && lines.length < 2) {
    lines.add(current.length > maxChars
        ? '${current.substring(0, maxChars)}…'
        : current);
  }
  return lines;
}

String _formatStamp(DateTime at) {
  const days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
  final local = at.toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final meridiem = local.hour < 12 ? 'AM' : 'PM';
  final offset = local.timeZoneOffset;
  final sign = offset.isNegative ? '-' : '+';
  final abs = offset.abs();
  return '${days[local.weekday - 1]}, ${two(local.day)}/${two(local.month)}/${local.year} '
      '${two(hour12)}:${two(local.minute)}:${two(local.second)} $meridiem '
      'GMT $sign${two(abs.inHours)}:${two(abs.inMinutes % 60)}';
}
