import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:secpat_mobile/core/camera/geotag_stamp.dart';

void main() {
  test('menempelkan geotag tanpa mengubah dimensi foto', () {
    final source = img.Image(width: 320, height: 240);
    img.fill(source, color: img.ColorRgb8(200, 200, 200));
    final tile = img.Image(width: 64, height: 64);
    img.fill(tile, color: img.ColorRgb8(40, 90, 40));

    final result = img.decodeImage(stampGeotag(
      img.encodeJpg(source),
      title: 'CP-MUSHOLA · Area Mushola',
      at: DateTime(2026, 12, 14, 9, 47),
      address: 'Kompleks TVRI Jateng, Jl. Gabus, Semarang, Jawa Tengah',
      mapTile: img.encodePng(tile),
      latitude: -7.05,
      longitude: 110.4,
      accuracyM: 5,
    ))!;

    expect(result.width, 320);
    expect(result.height, 240);
    // Strip gelap di bagian bawah menandakan geotag tergambar.
    expect(result.getPixel(10, 235).r, lessThan(120));
  });

  test('tanpa koordinat tetap menempel waktu dan label GPS kosong', () {
    final source = img.Image(width: 160, height: 120);
    img.fill(source, color: img.ColorRgb8(220, 220, 220));

    final result = img.decodeImage(stampGeotag(
      img.encodeJpg(source),
      title: 'Pos Satpam',
      at: DateTime(2026, 12, 14, 10, 0),
    ))!;

    expect(result.width, 160);
    expect(result.getPixel(5, 115).r, lessThan(120));
  });
}
