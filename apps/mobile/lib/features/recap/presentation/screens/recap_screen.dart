import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/feature_empty_state.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/page_header.dart';
import '../../domain/performance_recap.dart';

/// Seven-day local recap with a dependency-free bar chart.
class RecapScreen extends StatelessWidget {
  const RecapScreen({super.key, required this.recap});

  final PerformanceRecap recap;

  String _dayLabel(int index) {
    final day = DateTime.now().subtract(Duration(days: 6 - index));
    const names = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    return names[day.weekday - 1];
  }

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final maxCount = recap.dailyCounts.fold<int>(0, (a, b) => a > b ? a : b);
    final hasActivity =
        recap.roundsCompleted > 0 ||
        recap.checkpointsScanned > 0 ||
        recap.dailyCounts.any((count) => count > 0);

    if (!hasActivity) {
      return Scaffold(
        backgroundColor: glass.canvas,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PageHeader(
                title: 'Rekap Kinerja',
                subtitle: 'Tujuh hari terakhir',
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(12, 0, 12, 24),
                child: FeatureEmptyState(
                  icon: Icons.insights_outlined,
                  title: 'Belum ada aktivitas',
                  message: 'Putaran dan checkpoint yang tercatat dalam tujuh hari terakhir akan muncul di sini.',
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: glass.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PageHeader(
              title: 'Rekap Kinerja',
              subtitle: 'Tujuh hari terakhir',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _Metric(
                          label: 'Putaran selesai',
                          value: '${recap.roundsCompleted}',
                          color: glass.success,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Metric(
                          label: 'Checkpoint discan',
                          value: '${recap.checkpointsScanned}',
                          color: glass.accentText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Putaran per hari',
                          style: TextStyle(
                            color: glass.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 140,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (var i = 0; i < recap.dailyCounts.length; i++)
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        Text(
                                          '${recap.dailyCounts[i]}',
                                          style: TextStyle(
                                            color: glass.textMuted,
                                            fontSize: 9,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Container(
                                          height: maxCount == 0
                                              ? 4
                                              : (72 *
                                                      recap.dailyCounts[i] /
                                                      maxCount)
                                                  .clamp(4, 72),
                                          decoration: BoxDecoration(
                                            color: recap.dailyCounts[i] == 0
                                                ? glass.input
                                                : glass.accent,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _dayLabel(i),
                                          style: TextStyle(
                                            color: glass.textMuted,
                                            fontSize: 9,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Berdasarkan data di perangkat. Riwayat yang belum tersinkron mungkin belum lengkap.',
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

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(label, style: TextStyle(color: glass.textMuted, fontSize: 10.5)),
        ],
      ),
    );
  }
}
