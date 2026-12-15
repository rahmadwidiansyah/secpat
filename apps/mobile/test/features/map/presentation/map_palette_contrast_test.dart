import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/features/map/presentation/site_map_painter.dart';

double _luminance(Color color) {
  double channel(double value) =>
      value <= 0.03928 ? value / 12.92 : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(color.r) + 0.7152 * channel(color.g) + 0.0722 * channel(color.b);
}

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  final palettes = {
    'gelap': MapPalette.fromGlass(GlassColors.dark, isDark: true),
    'terang': MapPalette.fromGlass(GlassColors.light, isDark: false),
  };

  palettes.forEach((mode, palette) {
    test('jalan tetap terlihat di atas latar peta ($mode)', () {
      expect(_contrast(palette.road, palette.background), greaterThan(1.35));
      expect(_contrast(palette.roadEdge, palette.background), greaterThan(1.35));
    });

    test('atap gedung beda dari latar peta ($mode)', () {
      expect(_contrast(palette.roof, palette.background), greaterThan(1.35));
    });
  });
}
