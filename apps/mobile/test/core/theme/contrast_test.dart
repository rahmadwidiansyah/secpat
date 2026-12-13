import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _seed = Color(0xFF1565C0);

double _ratio(Color foreground, Color background) {
  final a = foreground.computeLuminance();
  final b = background.computeLuminance();
  final lighter = a > b ? a : b;
  final darker = a > b ? b : a;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  for (final brightness in Brightness.values) {
    group('${brightness.name} scheme contrast', () {
      final scheme = ColorScheme.fromSeed(
        seedColor: _seed,
        brightness: brightness,
      );

      final pairs = <String, (Color, Color)>{
        'primary/onPrimary': (scheme.onPrimary, scheme.primary),
        'primaryContainer/onPrimaryContainer': (
          scheme.onPrimaryContainer,
          scheme.primaryContainer
        ),
        'secondaryContainer/onSecondaryContainer': (
          scheme.onSecondaryContainer,
          scheme.secondaryContainer
        ),
        'tertiaryContainer/onTertiaryContainer': (
          scheme.onTertiaryContainer,
          scheme.tertiaryContainer
        ),
        'errorContainer/onErrorContainer': (
          scheme.onErrorContainer,
          scheme.errorContainer
        ),
        'surface/onSurface': (scheme.onSurface, scheme.surface),
        'surface/onSurfaceVariant': (scheme.onSurfaceVariant, scheme.surface),
        'surfaceContainerHighest/onSurfaceVariant': (
          scheme.onSurfaceVariant,
          scheme.surfaceContainerHighest
        ),
      };

      for (final entry in pairs.entries) {
        test('${entry.key} meets 4.5:1', () {
          final ratio = _ratio(entry.value.$1, entry.value.$2);
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason: '${entry.key} ratio is ${ratio.toStringAsFixed(2)}',
          );
        });
      }
    });
  }
}
