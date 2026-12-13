import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';

double _ratio(Color foreground, Color background) {
  final a = foreground.computeLuminance();
  final b = background.computeLuminance();
  final lighter = a > b ? a : b;
  final darker = a > b ? b : a;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  for (final (name, glass) in [
    ('dark', GlassColors.dark),
    ('light', GlassColors.light),
  ]) {
    final card = Color.alphaBlend(glass.card, glass.canvas);
    final elevated = Color.alphaBlend(glass.elevated, glass.canvas);

    group('$name glass contrast', () {
      final bodyPairs = <String, (Color, Color)>{
        'textPrimary/canvas': (glass.textPrimary, glass.canvas),
        'textPrimary/card': (glass.textPrimary, card),
        'textSecondary/card': (glass.textSecondary, card),
        'textMuted/card': (glass.textMuted, card),
        'textMuted/canvas': (glass.textMuted, glass.canvas),
        'textPrimary/elevated': (glass.textPrimary, elevated),
      };

      for (final entry in bodyPairs.entries) {
        test('${entry.key} meets AA 4.5:1', () {
          final ratio = _ratio(entry.value.$1, entry.value.$2);
          expect(ratio, greaterThanOrEqualTo(4.5),
              reason: '${entry.key} = ${ratio.toStringAsFixed(2)}');
        });
      }

      // Semantic colors are used for icons and large KPI numbers (3:1).
      final accentPairs = <String, (Color, Color)>{
        'success/card': (glass.success, card),
        'warning/card': (glass.warning, card),
        'danger/card': (glass.danger, card),
      };

      for (final entry in accentPairs.entries) {
        test('${entry.key} meets large-text 3:1', () {
          final ratio = _ratio(entry.value.$1, entry.value.$2);
          expect(ratio, greaterThanOrEqualTo(3.0),
              reason: '${entry.key} = ${ratio.toStringAsFixed(2)}');
        });
      }
    });
  }
}
