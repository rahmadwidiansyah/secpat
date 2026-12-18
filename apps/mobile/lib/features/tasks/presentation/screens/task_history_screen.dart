import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/core/widgets/glass_card.dart';
import 'package:secpat_mobile/core/widgets/page_header.dart';

import '../../domain/task_history.dart';
import 'round_history_detail_screen.dart';

/// Full "Jadwal & Tugas" page: every assignment, plus the rounds already
/// worked and their checkpoint/photo detail. The home tab stays today-only.
class TaskHistoryScreen extends StatelessWidget {
  const TaskHistoryScreen({
    super.key,
    required this.schedules,
    required this.rounds,
    required this.loadRoundCheckpoints,
  });

  final List<ScheduleTaskEntry> schedules;
  final List<RoundHistoryEntry> rounds;
  final Future<List<RoundCheckpointEntry>> Function(String sessionId)
      loadRoundCheckpoints;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final now = DateTime.now().toUtc();

    return Scaffold(
      backgroundColor: glass.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PageHeader(
              title: 'Jadwal & Tugas',
              subtitle: 'Semua jadwal dan riwayat putaran',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                children: [
                  _SectionTitle('Jadwal'),
                  if (schedules.isEmpty)
                    _EmptyNote('Belum ada jadwal untuk akun ini.')
                  else
                    for (final schedule in schedules) ...[
                      _ScheduleTile(entry: schedule, now: now),
                      const SizedBox(height: 8),
                    ],
                  const SizedBox(height: 10),
                  _SectionTitle('Riwayat Putaran'),
                  if (rounds.isEmpty)
                    _EmptyNote('Belum ada putaran yang dikerjakan.')
                  else
                    for (final round in rounds) ...[
                      _RoundTile(
                        entry: round,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => RoundHistoryDetailScreen(
                              round: round,
                              loadCheckpoints: loadRoundCheckpoints,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 6, 2, 8),
      child: Text(
        title,
        style: TextStyle(
          color: glass.textPrimary,
          fontWeight: FontWeight.w800,
          fontSize: 14,
        ),
      ),
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    return GlassCard(
      child: Text(
        message,
        style: TextStyle(color: glass.textMuted, fontSize: 12),
      ),
    );
  }
}

class _ScheduleTile extends StatelessWidget {
  const _ScheduleTile({required this.entry, required this.now});

  final ScheduleTaskEntry entry;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final label = scheduleTaskStatusLabel(entry, now);
    final color = switch (label) {
      'Aktif' => glass.success,
      'Selesai' => glass.textMuted,
      'Terlewat' || 'Dibatalkan' => glass.danger,
      _ => glass.accentText,
    };

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  entry.routeName,
                  style: TextStyle(
                    color: glass.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              _StatusChip(label: label, color: color),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${entry.shiftName} · ${DateFormat('dd MMM yyyy').format(entry.windowStartAt.toLocal())}',
            style: TextStyle(color: glass.textSecondary, fontSize: 11.5),
          ),
          if (entry.routes.isEmpty)
            Text(
              '${entry.completedRounds} dari ${entry.expectedRounds} putaran selesai',
              style: TextStyle(color: glass.textMuted, fontSize: 10.5),
            )
          else
            for (final route in entry.routes)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        route.routeName,
                        style: TextStyle(
                          color: glass.textSecondary,
                          fontSize: 11,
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
      ),
    );
  }
}

class _RoundTile extends StatelessWidget {
  const _RoundTile({required this.entry, required this.onTap});

  final RoundHistoryEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final when = entry.startedAt ?? entry.completedAt;
    final color = entry.isFinished ? glass.success : glass.accentText;

    return GlassCard(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry.routeName,
                        style: TextStyle(
                          color: glass.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    _StatusChip(
                      label: roundHistoryStatusLabel(entry),
                      color: color,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  when == null
                      ? '-'
                      : DateFormat('dd MMM yyyy, HH:mm').format(when.toLocal()),
                  style: TextStyle(color: glass.textSecondary, fontSize: 11.5),
                ),
                Text(
                  '${entry.checkpointCount} checkpoint · ${entry.photoCount} foto',
                  style: TextStyle(color: glass.textMuted, fontSize: 10.5),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, size: 18, color: glass.textMuted),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
