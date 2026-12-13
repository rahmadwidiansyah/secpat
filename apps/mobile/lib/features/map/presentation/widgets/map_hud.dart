import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../domain/map_models.dart';

/// "Next checkpoint" banner shown only while a round is active and a next
/// required checkpoint exists.
class MapHud extends StatelessWidget {
  const MapHud({
    super.key,
    required this.placement,
    required this.done,
    required this.total,
    required this.onScan,
  });

  final MapPlacement placement;
  final int done;
  final int total;
  final ValueChanged<MapPlacement> onScan;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);

    return GlassCard(
      blurSigma: 8,
      child: Row(
        children: [
          Icon(Icons.navigation_outlined, color: glass.accentText, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Checkpoint berikutnya',
                  style: TextStyle(color: glass.textMuted, fontSize: 10.5),
                ),
                Text(
                  placement.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: glass.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                if (total > 0)
                  Text(
                    '$done dari $total checkpoint selesai',
                    style: TextStyle(color: glass.textMuted, fontSize: 10.5),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: () => onScan(placement),
            child: const Text('Scan'),
          ),
        ],
      ),
    );
  }
}
