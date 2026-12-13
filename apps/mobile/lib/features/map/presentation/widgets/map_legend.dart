import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_card.dart';

/// Opens the map key in a sheet so it never covers the map itself.
Future<void> showMapLegend(BuildContext context) {
  final glass = GlassColors.of(context);
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: glass.sheet,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 4, 28, 28),
        child: const MapLegend(),
      ),
    ),
  );
}

/// Map key. Every color is paired with a text label, so color is never the
/// only signal.
class MapLegend extends StatelessWidget {
  const MapLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);

    final entries = <(Color, String, IconData)>[
      (glass.success, 'Checkpoint selesai', Icons.check_circle),
      (glass.accentText, 'Checkpoint berikutnya', Icons.radio_button_checked),
      (glass.textSecondary, 'Checkpoint belum discan', Icons.radio_button_unchecked),
      (glass.danger, 'Insiden darurat', Icons.warning_amber_rounded),
      (glass.warning, 'Insiden terbuka', Icons.report_problem_outlined),
      (glass.accent, 'Posisi Anda', Icons.my_location),
    ];

    return GlassCard(
      blurSigma: 6,
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Legenda',
            style: TextStyle(
              color: glass.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          for (final (color, label, icon) in entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 13, color: color),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(color: glass.textSecondary, fontSize: 11),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
