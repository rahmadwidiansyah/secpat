import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/feature_empty_state.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/page_header.dart';

/// One route's target inside the today's-target summary.
class TargetRouteProgress {
  const TargetRouteProgress({
    required this.routeName,
    required this.expectedRounds,
    required this.completedRounds,
  });

  final String routeName;
  final int expectedRounds;
  final int completedRounds;

  bool get targetReached =>
      expectedRounds > 0 && completedRounds >= expectedRounds;
}

/// "Target & Pencapaian" for today. Shows only values the app can prove from
/// local data; discipline points are omitted until the server provides them.
class TargetsScreen extends StatelessWidget {
  const TargetsScreen({
    super.key,
    required this.expectedRounds,
    required this.completedRounds,
    required this.requiredCheckpoints,
    required this.doneCheckpoints,
    this.assignmentName,
    this.routes = const [],
  });

  final int expectedRounds;
  final int completedRounds;
  final int requiredCheckpoints;
  final int doneCheckpoints;
  final String? assignmentName;

  /// Per-route targets; empty falls back to the aggregate numbers.
  final List<TargetRouteProgress> routes;

  bool get _hasAssignment => assignmentName != null || expectedRounds > 0;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);

    return Scaffold(
      backgroundColor: glass.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PageHeader(
              title: 'Target & Pencapaian',
              subtitle: 'Hari ini',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                children: [
                  if (!_hasAssignment)
                    const FeatureEmptyState(
                      icon: Icons.flag_outlined,
                      title: 'Belum ada target',
                      message: 'Target hari ini muncul setelah jadwal dan penugasan tersinkron ke perangkat.',
                    )
                  else ...[
                    GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (assignmentName != null)
                            Text(
                              assignmentName!,
                              style: TextStyle(
                                color: glass.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          const SizedBox(height: 6),
                          Text(
                            '$completedRounds dari $expectedRounds putaran selesai',
                            style: TextStyle(
                              color: glass.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: expectedRounds == 0
                                  ? 0
                                  : (completedRounds / expectedRounds).clamp(
                                      0,
                                      1,
                                    ),
                              minHeight: 6,
                              backgroundColor: glass.input,
                            ),
                          ),
                          if (routes.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            for (final route in routes)
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        route.routeName,
                                        style: TextStyle(
                                          color: glass.textSecondary,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${route.completedRounds}/${route.expectedRounds} putaran'
                                      '${route.targetReached ? ' · target tercapai' : ''}',
                                      style: TextStyle(
                                        color: route.targetReached
                                            ? glass.success
                                            : glass.textMuted,
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                    if (requiredCheckpoints > 0) ...[
                      const SizedBox(height: 10),
                      GlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Putaran aktif',
                              style: TextStyle(
                                color: glass.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$doneCheckpoints dari $requiredCheckpoints checkpoint wajib',
                              style: TextStyle(
                                color: glass.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 10),
                  Text(
                    'Poin kedisiplinan belum ditampilkan karena belum ada datanya di perangkat.',
                    style: TextStyle(color: glass.textMuted, fontSize: 10.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
