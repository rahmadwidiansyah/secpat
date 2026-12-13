import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../domain/map_models.dart';

/// Bottom sheet card for the selected pin. Read-only except for the scan
/// action, which is delegated to the caller.
class MapInspectorCard extends StatelessWidget {
  const MapInspectorCard({
    super.key,
    required this.placement,
    required this.hasActiveRound,
    required this.onScan,
    required this.onOpenIncident,
    required this.onOpenCheckpointDetail,
    required this.onClose,
  });

  final MapPlacement placement;
  final bool hasActiveRound;
  final ValueChanged<MapPlacement> onScan;
  final ValueChanged<MapPlacement> onOpenIncident;
  final ValueChanged<MapPlacement> onOpenCheckpointDetail;
  final VoidCallback onClose;

  String get _sourceLabel => switch (placement.source) {
        PlacementSource.gps => 'Perkiraan dari GPS',
        PlacementSource.anchor => 'Titik peta',
        PlacementSource.approximate => 'Perkiraan lokasi',
      };

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final isIncident = placement.type == MapMarkerType.incident;

    return GlassCard(
      elevated: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isIncident ? Icons.report_problem_outlined : Icons.pin_drop_outlined,
                size: 18,
                color: isIncident ? glass.warning : glass.accentText,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  placement.code.isEmpty ? placement.label : placement.code,
                  style: TextStyle(
                    color: glass.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Tutup detail',
                onPressed: onClose,
                icon: Icon(Icons.close, size: 18, color: glass.textMuted),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          Text(
            placement.label,
            style: TextStyle(color: glass.textPrimary, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            [
              if (placement.zoneName != null) placement.zoneName!,
              if (placement.buildingName != null) placement.buildingName!,
              if (!isIncident) _sourceLabel,
              if (placement.order != null) 'Urutan ${placement.order}',
            ].join(' · '),
            style: TextStyle(color: glass.textMuted, fontSize: 11.5),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                if (isIncident) {
                  onOpenIncident(placement);
                } else if (hasActiveRound && !placement.isDone) {
                  onScan(placement);
                } else {
                  onOpenCheckpointDetail(placement);
                }
              },
              child: Text(
                isIncident
                    ? 'Buka detail insiden'
                    : hasActiveRound && !placement.isDone
                        ? 'Scan checkpoint'
                        : 'Lihat detail',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
