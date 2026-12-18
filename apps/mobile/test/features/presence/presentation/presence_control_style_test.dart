import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/features/presence/presentation/presence_control_style.dart';

void main() {
  const glass = GlassColors.dark;

  test('state tidak siaga tetap terlihat dan bukan warna kanvas', () {
    final off = presenceControlStyle(glass, siaga: false);

    expect(off.track, isNot(glass.canvas));
    expect(off.thumb, isNot(glass.canvas));
    expect(off.border, glass.accentBorder);
    expect(off.label, glass.textPrimary);
    expect(off.icon, glass.accentText);
  });

  test('state siaga memakai semantik sukses', () {
    final on = presenceControlStyle(glass, siaga: true);

    expect(on.track, glass.successBg);
    expect(on.border, glass.successBorder);
    expect(on.icon, glass.success);
    expect(on.label, glass.textPrimary);
  });

  test('dua state dapat dibedakan tanpa warna', () {
    final off = presenceControlStyle(glass, siaga: false);
    final on = presenceControlStyle(glass, siaga: true);

    expect(off.track, isNot(on.track));
    expect(off.border, isNot(on.border));
    expect(off.icon, isNot(on.icon));
  });
}
