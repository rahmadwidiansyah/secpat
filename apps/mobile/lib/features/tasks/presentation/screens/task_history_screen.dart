import 'package:flutter/material.dart';
import 'package:secpat_mobile/core/utils/indonesian_date.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/core/widgets/app_date_picker.dart';
import 'package:secpat_mobile/core/widgets/feature_empty_state.dart';
import 'package:secpat_mobile/core/widgets/glass_card.dart';
import 'package:secpat_mobile/core/widgets/page_header.dart';

import '../../domain/task_history.dart';
import 'round_history_detail_screen.dart';

/// Full "Jadwal & Tugas" page: every assignment, plus the rounds already
/// worked and their checkpoint/photo detail. The home tab stays today-only.
class TaskHistoryScreen extends StatefulWidget {
  const TaskHistoryScreen({
    super.key,
    required this.schedules,
    required this.rounds,
    required this.loadRoundCheckpoints,
    this.now,
  });

  final List<ScheduleTaskEntry> schedules;
  final List<RoundHistoryEntry> rounds;
  final Future<List<RoundCheckpointEntry>> Function(String sessionId)
  loadRoundCheckpoints;
  final DateTime? now;

  @override
  State<TaskHistoryScreen> createState() => _TaskHistoryScreenState();
}

class _TaskHistoryScreenState extends State<TaskHistoryScreen> {
  late DateTime _selectedDate = DateUtils.dateOnly(_now());

  DateTime _now() => widget.now ?? DateTime.now();

  bool _onSelectedDate(DateTime? value) {
    if (value == null) return false;
    return DateUtils.isSameDay(value.toLocal(), _selectedDate);
  }

  Future<void> _pickDate() async {
    final picked = await showAppDatePicker(context, initialDate: _selectedDate);
    if (picked != null) {
      setState(() => _selectedDate = DateUtils.dateOnly(picked));
    }
  }

  void _selectDay(int offset) {
    setState(() {
      _selectedDate = DateUtils.dateOnly(
        _now().add(Duration(days: offset)),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final now = _now().toUtc();
    final schedules = widget.schedules
        .where((entry) => _onSelectedDate(entry.windowStartAt))
        .toList(growable: false);
    final rounds = widget.rounds
        .where((entry) => _onSelectedDate(entry.startedAt ?? entry.completedAt))
        .toList(growable: false);

    return Scaffold(
      backgroundColor: glass.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PageHeader(
              title: 'Jadwal & Tugas',
              subtitle: 'Jadwal dan riwayat per tanggal',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                children: [
                  _SectionTitle('Jadwal'),
                  _DateFilter(
                    selectedDate: _selectedDate,
                    referenceDate: DateUtils.dateOnly(_now()),
                    onPickDate: _pickDate,
                    onSelectYesterday: () => _selectDay(-1),
                    onSelectToday: () => _selectDay(0),
                    onSelectTomorrow: () => _selectDay(1),
                  ),
                  const SizedBox(height: 8),
                  if (schedules.isEmpty)
                    const FeatureEmptyState(
                      icon: Icons.event_busy_outlined,
                      title: 'Tidak ada jadwal',
                      message: 'Belum ada jadwal pada tanggal ini. Coba pilih tanggal lain.',
                    )
                  else
                    for (final schedule in schedules) ...[
                      _ScheduleTile(entry: schedule, now: now),
                      const SizedBox(height: 8),
                    ],
                  const SizedBox(height: 10),
                  _SectionTitle('Riwayat Putaran'),
                  if (rounds.isEmpty)
                    const FeatureEmptyState(
                      icon: Icons.history_toggle_off,
                      title: 'Belum ada riwayat putaran',
                      message: 'Putaran yang selesai pada tanggal ini akan muncul di sini.',
                    )
                  else
                    for (final round in rounds) ...[
                      _RoundTile(
                        entry: round,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => RoundHistoryDetailScreen(
                              round: round,
                              loadCheckpoints: widget.loadRoundCheckpoints,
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

class _DateFilter extends StatelessWidget {
  const _DateFilter({
    required this.selectedDate,
    required this.referenceDate,
    required this.onPickDate,
    required this.onSelectYesterday,
    required this.onSelectToday,
    required this.onSelectTomorrow,
  });

  final DateTime selectedDate;
  final DateTime referenceDate;
  final VoidCallback onPickDate;
  final VoidCallback onSelectYesterday;
  final VoidCallback onSelectToday;
  final VoidCallback onSelectTomorrow;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final isToday = DateUtils.isSameDay(selectedDate, referenceDate);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onPickDate,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_month_outlined,
                    size: 18,
                    color: glass.accentText,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formatIndonesianDate(selectedDate),
                    style: TextStyle(
                      color: glass.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.expand_more, size: 18, color: glass.textSecondary),
                  const Spacer(),
                  Text(
                    isToday ? 'Hari ini' : 'Pilih tanggal',
                    style: TextStyle(color: glass.textSecondary, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: [
              _DayChip(label: 'Kemarin', onTap: onSelectYesterday),
              _DayChip(
                label: 'Hari ini',
                onTap: onSelectToday,
                active: isToday,
              ),
              _DayChip(label: 'Besok', onTap: onSelectTomorrow),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? glass.accentSoft : glass.input,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? glass.accentBorder : glass.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? glass.accentText : glass.textSecondary,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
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
            '${entry.shiftName} · ${formatIndonesianDate(entry.windowStartAt.toLocal())}',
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
                      : formatIndonesianDate(when.toLocal(), pattern: 'dd MMM yyyy, HH:mm'),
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
