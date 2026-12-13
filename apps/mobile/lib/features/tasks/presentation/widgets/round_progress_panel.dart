import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../patrol/domain/entities/patrol_session.dart';

/// Progress for the active round. Shows checkpoint completion only: the local
/// session row always stores run number 1 and the server-assigned number is
/// never pulled back, so a "Putaran ke-N" label would be a lie.
class RoundProgressPanel extends StatelessWidget {
  const RoundProgressPanel({
    super.key,
    required this.session,
    required this.done,
    required this.requiredCount,
  });

  final PatrolSession session;
  final int done;
  final int requiredCount;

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
