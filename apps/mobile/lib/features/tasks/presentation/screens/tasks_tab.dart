import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../duty/domain/entities/duty_assignment.dart';
import '../../../duty/presentation/bloc/duty_bloc.dart';
import '../../../duty/presentation/bloc/duty_state.dart';
import '../../../patrol/domain/entities/route_checkpoint.dart';
import '../../../patrol/presentation/bloc/patrol_bloc.dart';
import '../../../patrol/presentation/bloc/patrol_state.dart';
import '../../domain/schedule_status.dart';
import '../widgets/checkpoint_timeline.dart';
import '../widgets/round_progress_panel.dart';
import '../widgets/slide_action_dock.dart';

/// Second top tab: today's schedules, the on-duty summary, the active round's
/// checkpoint actions, and the single primary action dock.
class TasksTab extends StatefulWidget {
  const TasksTab({
    super.key,
    required this.onScan,
    required this.onCheckIn,
    required this.onStartRound,
    required this.onCompleteRound,
    required this.onCheckOut,
    required this.onDuty,
    required this.onSetOnDuty,
    this.completedRoundsByAssignment,
  });

  final ValueChanged<RouteCheckpoint> onScan;
  final ValueChanged<DutyAssignment> onCheckIn;
  final ValueChanged<DutyAssignment> onStartRound;
  final VoidCallback onCompleteRound;
  final VoidCallback onCheckOut;

  /// On-duty presence: its own state, not a duty session check-in and not a
  /// patrol round. Check-in is only offered while it is true.
  final bool onDuty;
  final ValueChanged<bool> onSetOnDuty;

  /// Completed rounds per assignment, streamed from the database so the card
  /// and dock labels can offer a re-patrol or mark the target as reached.
  final Stream<Map<String, int>>? completedRoundsByAssignment;

  @override
  State<TasksTab> createState() => _TasksTabState();
}

class _TasksTabState extends State<TasksTab> {
  DutyAssignment? _selected;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DutyBloc, DutyState>(
      builder: (context, dutyState) {
        return BlocBuilder<PatrolBloc, PatrolState>(
          builder: (context, patrol) {
            final rounds = widget.completedRoundsByAssignment;
            if (rounds == null) return _tab(dutyState, patrol, const {});
            return StreamBuilder<Map<String, int>>(
              stream: rounds,
              builder: (context, snapshot) =>
                  _tab(dutyState, patrol, snapshot.data ?? const {}),
            );
          },
        );
      },
    );
  }

  Widget _tab(
    DutyState dutyState,
    PatrolState patrol,
    Map<String, int> roundsByAssignment,
  ) {
    final schedules = switch (dutyState) {
      SchedulesLoaded(:final schedules) => schedules,
      _ => const <DutyAssignment>[],
    };
    final hasDutySession = dutyState is SchedulesLoaded
        ? dutyState.activeDutySession != null
        : dutyState is DutyActive;
    final dock = _dockFor();

    return Column(
      children: [
        Expanded(
          child:
              _body(dutyState, patrol, schedules, hasDutySession, roundsByAssignment),
        ),
        if (dock != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
            child: SlideActionDock(
              label: dock.label,
              icon: dock.icon,
              semanticsLabel: dock.label,
              enabled: dock.enabled,
              onConfirmed: dock.onConfirmed ?? () {},
            ),
          ),
      ],
    );
  }

  Widget _body(
    DutyState dutyState,
    PatrolState patrol,
    List<DutyAssignment> schedules,
    bool hasDutySession,
    Map<String, int> roundsByAssignment,
  ) {
    final glass = GlassColors.of(context);

    if (hasDutySession) {
      final active = patrol is PatrolActive ? patrol : null;
      final required =
          active?.routeCheckpoints.where((rc) => rc.isRequired).length ?? 0;
      final done = active?.completedEvents.length ?? 0;
      final target = _currentAssignment(dutyState, schedules);
      final rounds =
          target == null ? 0 : roundsByAssignment[target.assignmentId] ?? 0;
      final expected = target?.expectedPatrolCount ?? 0;
      final targetReached = expected > 0 && rounds >= expected;

      return ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        children: [
          GlassCard(
            elevated: true,
            child: Row(
              children: [
                Icon(Icons.shield_outlined, color: glass.success, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Sedang bertugas',
                    style: TextStyle(
                      color: glass.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: widget.onCheckOut,
                  child: const Text('Check-out'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (active != null) ...[
            RoundProgressPanel(
              session: active.patrolSession,
              done: done,
              requiredCount: required,
            ),
            const SizedBox(height: 10),
            CheckpointTimeline(
              checkpoints: active.routeCheckpoints,
              doneCheckpointIds: {
                for (final event in active.completedEvents) event.checkpointId,
              },
              onScan: widget.onScan,
              enabled: true,
            ),
            if (active.allRequiredCompleted) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () async {
                    final confirmed = await _confirmAction(
                      title: 'Selesaikan putaran?',
                      message:
                          'Semua checkpoint wajib sudah selesai. Putaran ini akan ditutup.',
                      confirmLabel: 'Selesaikan',
                    );
                    if (confirmed) widget.onCompleteRound();
                  },
                  icon: const Icon(Icons.flag_outlined),
                  label: const Text('Selesaikan Putaran'),
                ),
              ),
            ],
          ] else
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Belum ada putaran aktif',
                    style: TextStyle(
                      color: glass.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    targetReached
                        ? 'Semua putaran untuk jadwal ini sudah selesai.'
                        : 'Mulai putaran patroli saat sudah siap.',
                    style: TextStyle(color: glass.textMuted, fontSize: 12),
                  ),
                  if (target != null) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: targetReached
                            ? null
                            : () async {
                                final confirmed = await _confirmAction(
                                  title: rounds > 0
                                      ? 'Mulai patroli ulang?'
                                      : 'Mulai patroli?',
                                  message:
                                      'Putaran ${rounds + 1} dari $expected untuk ${target.routeName}. Pastikan Anda sudah siap berkeliling.',
                                  confirmLabel: 'Mulai',
                                );
                                if (confirmed) widget.onStartRound(target);
                              },
                        icon: Icon(
                          targetReached
                              ? Icons.task_alt
                              : rounds > 0
                                  ? Icons.replay
                                  : Icons.play_arrow,
                        ),
                        label: Text(
                          targetReached
                              ? 'Semua Putaran Selesai'
                              : rounds > 0
                                  ? 'Patroli Ulang'
                                  : 'Mulai Patroli',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      );
    }

    if (schedules.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Tidak ada jadwal patroli hari ini.',
            textAlign: TextAlign.center,
            style: TextStyle(color: glass.textMuted),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      children: [
        _ScheduleList(
          schedules: schedules,
          now: DateTime.now(),
          selectedId: _selected?.assignmentId,
          roundsByAssignment: roundsByAssignment,
          canStart: widget.onDuty,
          onSelect: _select,
          onStart: widget.onCheckIn,
        ),
      ],
    );
  }

  void _select(DutyAssignment assignment) {
    setState(() => _selected = assignment);
  }

  DutyAssignment? _firstReady(List<DutyAssignment> schedules) {
    final now = DateTime.now();
    for (final schedule in schedules) {
      if (deriveScheduleStatus(schedule, now) == ScheduleStatus.ready) {
        return schedule;
      }
    }
    return null;
  }

  DutyAssignment? _currentAssignment(
    DutyState dutyState,
    List<DutyAssignment> schedules,
  ) {
    final activeAssignmentId = dutyState is SchedulesLoaded
        ? dutyState.activeDutySession?.assignmentId
        : null;
    if (activeAssignmentId != null) {
      for (final schedule in schedules) {
        if (schedule.assignmentId == activeAssignmentId) return schedule;
      }
    }
    return _selected ??
        _firstReady(schedules) ??
        (schedules.isEmpty ? null : schedules.first);
  }

  Future<bool> _confirmAction({
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  _DockSpec? _dockFor() {
    // The slider is only for On/Off Duty; starting a task is a button.
    if (widget.onDuty) return null;
    return _DockSpec(
      label: 'Geser untuk On Duty',
      icon: Icons.power_settings_new,
      enabled: true,
      onConfirmed: () => widget.onSetOnDuty(true),
    );
  }
}

class _DockSpec {
  const _DockSpec({
    required this.label,
    required this.icon,
    required this.enabled,
    this.onConfirmed,
  });

  final String label;
  final IconData icon;
  final bool enabled;
  final VoidCallback? onConfirmed;
}

class _ScheduleList extends StatelessWidget {
  const _ScheduleList({
    required this.schedules,
    required this.now,
    required this.selectedId,
    required this.roundsByAssignment,
    required this.canStart,
    required this.onSelect,
    required this.onStart,
  });

  final List<DutyAssignment> schedules;
  final DateTime now;
  final String? selectedId;
  final Map<String, int> roundsByAssignment;
  final bool canStart;
  final ValueChanged<DutyAssignment> onSelect;
  final ValueChanged<DutyAssignment> onStart;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final schedule in schedules) ...[
          _ScheduleCard(
            assignment: schedule,
            status: deriveScheduleStatus(schedule, now),
            selected: selectedId == schedule.assignmentId,
            completedRounds: roundsByAssignment[schedule.assignmentId] ?? 0,
            canStart: canStart,
            onSelect: () => onSelect(schedule),
            onStart: () => onStart(schedule),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({
    required this.assignment,
    required this.status,
    required this.selected,
    required this.completedRounds,
    required this.canStart,
    required this.onSelect,
    required this.onStart,
  });

  final DutyAssignment assignment;
  final ScheduleStatus status;
  final bool selected;
  final int completedRounds;
  final bool canStart;
  final VoidCallback onSelect;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final ready = status == ScheduleStatus.ready;
    final expected = assignment.expectedPatrolCount;
    final targetReached = expected > 0 && completedRounds >= expected;
    final color = switch (status) {
      ScheduleStatus.ready => glass.success,
      ScheduleStatus.upcoming => glass.accentText,
      ScheduleStatus.expired => glass.danger,
      ScheduleStatus.done => glass.textMuted,
    };
    final actionLabel = status == ScheduleStatus.done || targetReached
        ? 'Selesai'
        : completedRounds > 0
            ? 'Patroli Ulang'
            : 'Mulai';

    return GlassCard(
      onTap: onSelect,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  assignment.routeName,
                  style: TextStyle(
                    color: glass.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: color.withValues(alpha: 0.35)),
                ),
                child: Text(
                  scheduleStatusLabel(status),
                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${assignment.shiftName} · ${_time(assignment.startsAt)}–${_time(assignment.endsAt)}',
            style: TextStyle(color: glass.textSecondary, fontSize: 11.5),
          ),
          Text(
            completedRounds > 0
                ? '$completedRounds dari $expected putaran selesai'
                : 'Target $expected putaran',
            style: TextStyle(color: glass.textMuted, fontSize: 10.5),
          ),
          if (ready || selected) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: ready && canStart && !targetReached ? onStart : null,
                child: Text(actionLabel),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _time(DateTime value) {
    final local = value.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
}
