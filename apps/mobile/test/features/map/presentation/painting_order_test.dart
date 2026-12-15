import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/map/domain/map_models.dart';
import 'package:secpat_mobile/features/map/domain/site_layout.dart';
import 'package:secpat_mobile/features/map/presentation/site_map_painter.dart';

SiteBuilding _building(String id, String style, double y) => SiteBuilding(
      id: id,
      name: id,
      style: style,
      x: 0,
      y: y,
      w: 20,
      d: 20,
      h: 10,
    );

void main() {
  test('parkir digambar sebelum bangunan walau lebih dekat kamera', () {
    final studio = _building('STUDIO', 'studio', -50);
    final parking = _building('PARKIR', 'parking', 80);

    final order = paintingOrder(
      [parking, studio],
      const MapCamera(yaw: 0, pitch: 1.54, zoom: 1),
    );

    expect(order.map((b) => b.id), ['PARKIR', 'STUDIO']);
  });

  test('bangunan bertingkat tetap diurutkan dari belakang ke depan', () {
    final back = _building('BACK', 'office', -80);
    final front = _building('FRONT', 'office', 60);

    final order = paintingOrder(
      [front, back],
      const MapCamera(yaw: 0, pitch: 1.54, zoom: 1),
    );

    expect(order.map((b) => b.id), ['BACK', 'FRONT']);
  });
}
