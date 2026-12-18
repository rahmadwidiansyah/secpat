import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../patrol/domain/entities/patrol_session.dart';

/// Progress for the active round. The run number comes from the synced patrol
/// session; the target comes from the assignment route, so neither is invented.
class RoundProgressPanel extends StatelessWidget {
  const RoundProgressPanel({
    super.key,
    required this.session,
    required this.done,
    required this.requiredCount,
    required this.target,
  });

  final PatrolSession session;
  final int done;
  final int requiredCount;
  final int target;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Putaran berjalan',
            style: TextStyle(
              color: glass.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            target > 0
                ? 'Putaran ${session.runNumber} dari $target'
                : 'Putaran ${session.runNumber}',
            style: TextStyle(color: glass.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            '$done dari $requiredCount checkpoint selesai',
            style: TextStyle(color: glass.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: requiredCount == 0 ? 0 : (done / requiredCount).clamp(0, 1),
              minHeight: 5,
              backgroundColor: glass.input,
            ),
          ),
        ],
      ),
    );
  }
}
