import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/camera/camera_cover.dart';

void main() {
  test('preview lebar dipotong atas-bawah, bukan diregangkan', () {
    final size = coverSize(const Size(400, 300), 16 / 9);
    expect(size.height, 300);
    expect(size.width, closeTo(533.33, 0.01));
  });

  test('kotak lebih lebar dari preview mengisi lebar', () {
    final size = coverSize(const Size(400, 400), 1);
    expect(size, const Size(400, 400));
  });

  test('preview tinggi dipotong kiri-kanan', () {
    final size = coverSize(const Size(300, 400), 3 / 4);
    expect(size.height, 400);
    expect(size.width, closeTo(300, 0.01));
  });

  test('rasio tidak valid memakai ukuran kotak', () {
    expect(coverSize(const Size(10, 20), 0), const Size(10, 20));
  });
}
