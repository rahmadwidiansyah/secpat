import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';

void main() {
  test('dark memakai aksen biru desain', () {
    expect(GlassColors.dark.accent, const Color(0xFF2563EB));
    expect(GlassColors.dark.accentText, const Color(0xFF60A5FA));
  });

  test('light memakai aksen biru gelap desain', () {
    expect(GlassColors.light.accent, const Color(0xFF1D4ED8));
  });

  test('lerp ikut menginterpolasi aksen', () {
    final mid = GlassColors.dark.lerp(GlassColors.light, 0.5);
    expect(mid.accent, isNot(GlassColors.dark.accent));
    expect(mid.accent, isNot(GlassColors.light.accent));
  });

  test('tombol utama tetap kontras, bukan biru', () {
    final theme = buildAppTheme(Brightness.dark);
    expect(theme.colorScheme.primary, GlassColors.dark.textPrimary);
    expect(theme.extension<GlassColors>()!.accent, GlassColors.dark.accent);
  });
}
