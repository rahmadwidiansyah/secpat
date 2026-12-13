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
  });

  final ValueChanged<RouteCheckpoint> onScan;
  final ValueChanged<DutyAssignment> onCheckIn;
  final ValueChanged<DutyAssignment> onStartRound;
  final VoidCallback onCompleteRound;
  final VoidCallback onCheckOut;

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
            final schedules = switch (dutyState) {
              SchedulesLoaded(:final schedules) => schedules,
              _ => const <DutyAssignment>[],
            };
            final onDuty = dutyState is SchedulesLoaded
                ? dutyState.activeDutySession != null
                : dutyState is DutyActive;
            final dock = _dockFor(dutyState, patrol, schedules, onDuty);

            return Column(
              children: [
                Expanded(
                  child: _body(dutyState, patrol, schedules, onDuty),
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
          },
        );
      },
    );
  }

  Widget _body(
    DutyState dutyState,
    PatrolState patrol,
    List<DutyAssignment> schedules,
    bool onDuty,
  ) {
    final glass = GlassColors.of(context);

    if (onDuty) {
      final active = patrol is PatrolActive ? patrol : null;
      final required =
          active?.routeCheckpoints.where((rc) => rc.isRequired).length ?? 0;
      final done = active?.completedEvents.length ?? 0;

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
                    'Pilih jadwal lalu mulai putaran patroli.',
                    style: TextStyle(color: glass.textMuted, fontSize: 12),
                  ),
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
          onSelect: _select,
          onStart: widget.onStartRound,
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

  _DockSpec? _dockFor(
    DutyState dutyState,
    PatrolState patrol,
    List<DutyAssignment> schedules,
    bool onDuty,
  ) {
    final selected = _selected ??
        _firstReady(schedules) ??
        (schedules.isEmpty ? null : schedules.first);

    if (onDuty) {
      if (patrol is PatrolActive) {
        if (!patrol.allRequiredCompleted) return null;
        return _DockSpec(
          label: 'Geser selesaikan putaran',
          icon: Icons.flag_outlined,
          enabled: true,
          onConfirmed: widget.onCompleteRound,
        );
      }
      final target = selected ?? (schedules.isEmpty ? null : schedules.first);
      if (target == null) return null;
      return _DockSpec(
        label: 'Geser untuk mulai putaran',
        icon: Icons.play_arrow,
        enabled: true,
        onConfirmed: () => widget.onStartRound(target),
      );
    }

    if (selected == null) {
      return const _DockSpec(
        label: 'Tidak ada jadwal siap',
        icon: Icons.schedule,
        enabled: false,
      );
    }

    final status = deriveScheduleStatus(selected, DateTime.now());
    if (status == ScheduleStatus.ready) {
      return _DockSpec(
        label: 'Geser untuk mulai tugas',
        icon: Icons.login,
        enabled: true,
        onConfirmed: () => widget.onCheckIn(selected),
      );
    }

    return _DockSpec(
      label: status == ScheduleStatus.expired
          ? 'Jadwal sudah terlewat'
          : status == ScheduleStatus.done
              ? 'Jadwal sudah selesai'
              : 'Belum waktunya',
      icon: Icons.schedule,
      enabled: false,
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
    required this.onSelect,
    required this.onStart,
  });

  final List<DutyAssignment> schedules;
  final DateTime now;
  final String? selectedId;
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
    required this.onSelect,
    required this.onStart,
  });

  final DutyAssignment assignment;
  final ScheduleStatus status;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final ready = status == ScheduleStatus.ready;
    final color = switch (status) {
      ScheduleStatus.ready => glass.success,
      ScheduleStatus.upcoming => glass.accentText,
      ScheduleStatus.expired => glass.danger,
      ScheduleStatus.done => glass.textMuted,
    };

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
            'Target ${assignment.expectedPatrolCount} putaran',
            style: TextStyle(color: glass.textMuted, fontSize: 10.5),
          ),
          if (ready || selected) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: ready ? onStart : null,
                child: const Text('Mulai'),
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
