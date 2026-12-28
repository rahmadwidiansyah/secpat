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
import '../../domain/route_round_progress.dart';
import '../../domain/schedule_status.dart';
import '../widgets/checkpoint_timeline.dart';
import '../widgets/slide_action_dock.dart';

typedef StartRouteCallback = void Function(
  DutyAssignment assignment,
  AssignmentRoute route,
);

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
    this.routeProgress,
    this.online = true,
  });

  final ValueChanged<RouteCheckpoint> onScan;
  final ValueChanged<DutyAssignment> onCheckIn;
  final StartRouteCallback onStartRound;
  final VoidCallback onCompleteRound;
  final VoidCallback onCheckOut;

  /// On-duty presence: its own state, not a duty session check-in and not a
  /// patrol round. Check-in is only offered while it is true.
  final bool onDuty;
  final ValueChanged<bool> onSetOnDuty;

  /// Per-route completed rounds and running state, streamed from the database
  /// so the cards stay correct offline.
  final Stream<Map<String, RouteRoundProgress>>? routeProgress;
  final bool online;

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
            final progress = widget.routeProgress;
            if (progress == null) return _tab(dutyState, patrol, const {});
            return StreamBuilder<Map<String, RouteRoundProgress>>(
              stream: progress,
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
    Map<String, RouteRoundProgress> progress,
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
          child: _body(dutyState, patrol, schedules, hasDutySession, progress),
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
    Map<String, RouteRoundProgress> progress,
  ) {
    final glass = GlassColors.of(context);

    if (dutyState is DutyError) {
      return Center(
        child: GlassCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, color: glass.danger, size: 22),
              const SizedBox(height: 8),
              Text(
                dutyState.message,
                textAlign: TextAlign.center,
                style: TextStyle(color: glass.textPrimary, fontSize: 12.5),
              ),
              const SizedBox(height: 6),
              Text(
                'Periksa koneksi lalu coba lagi.',
                style: TextStyle(color: glass.textMuted, fontSize: 11),
              ),
            ],
          ),
        ),
      );
    }

    if (hasDutySession) {
      final active = patrol is PatrolActive ? patrol : null;
      final activeRouteId = active?.patrolSession.routeId;
      final required =
          active?.routeCheckpoints.where((rc) => rc.isRequired).length ?? 0;
      final done = active?.completedEvents.length ?? 0;
      final target = _currentAssignment(dutyState, schedules);

      return ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        children: [
          if (active == null) ...[
            GlassCard(
              elevated: true,
              child: Row(
                children: [
                  Icon(Icons.shield_outlined, color: glass.success, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sedang bertugas',
                          style: TextStyle(
                            color: glass.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (target != null)
                          Text(
                            '${target.shiftName} · ${target.routeLabel}',
                            style: TextStyle(
                              color: glass.textMuted,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => _confirmCheckOut(target, progress),
                    child: const Text('Check-out'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (target != null)
              _RoutesPanel(
                assignment: target,
                progress: progress,
                activeRouteId: activeRouteId,
                canStart: widget.onDuty,
                onStartRoute: widget.onStartRound,
              ),
            const SizedBox(height: 10),
          ] else ...[
            _PatrolSummary(
              assignment: target,
              progress: progress,
              activeRouteId: activeRouteId,
              done: done,
              total: required,
            ),
            const SizedBox(height: 10),
          ],
          if (active != null) ...[
            CheckpointTimeline(
              checkpoints: active.routeCheckpoints,
              doneCheckpointIds: {
                for (final event in active.completedEvents) event.checkpointId,
              },
              photoByCheckpoint: {
                for (final event in active.completedEvents)
                  if (event.photoPath != null || event.selfiePath != null)
                    event.checkpointId: event.photoPath ?? event.selfiePath!,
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
                      message: 'Semua checkpoint wajib sudah selesai. Putaran ini akan ditutup.',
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
              child: Text(
                'Belum ada putaran aktif. Pilih salah satu rute di atas.',
                style: TextStyle(color: glass.textMuted, fontSize: 12),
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
          progress: progress,
          canStart: widget.onDuty,
          online: widget.online,
          onSelect: _select,
          onCheckIn: widget.onCheckIn,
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

  Future<void> _confirmCheckOut(
    DutyAssignment? target,
    Map<String, RouteRoundProgress> progress,
  ) async {
    var belowTarget = false;
    if (target != null) {
      for (final route in target.effectiveRoutes) {
        final entry =
            progress[RouteRoundProgress.key(
              target.assignmentId,
              route.routeId,
            )];
        if ((entry?.completedRounds ?? 0) < route.expectedPatrolCount) {
          belowTarget = true;
          break;
        }
      }
    }

    final confirmed = await _confirmAction(
      title: 'Check-out dari tugas?',
      message: belowTarget
          ? 'Ada rute yang belum memenuhi target. Setelah check-out, tugas akan tercatat Tidak lengkap.'
          : 'Akhiri sesi tugas sekarang?',
      confirmLabel: 'Check-out',
    );
    if (confirmed) widget.onCheckOut();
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
    // The slider is only for presence (Siaga/Tidak siaga); starting a task is a button.
    if (widget.onDuty) return null;
    return _DockSpec(
      label: 'Geser untuk Siaga',
      icon: Icons.power_settings_new,
      enabled: true,
      onConfirmed: () => widget.onSetOnDuty(true),
    );
  }
}

/// Satu kartu ringkas selama patroli: rute, shift, putaran, dan progres.
class _PatrolSummary extends StatelessWidget {
  const _PatrolSummary({
    required this.assignment,
    required this.progress,
    required this.activeRouteId,
    required this.done,
    required this.total,
  });

  final DutyAssignment? assignment;
  final Map<String, RouteRoundProgress> progress;
  final String? activeRouteId;
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final muted = TextStyle(color: glass.textSecondary, fontSize: 12);
    final title = TextStyle(
      color: glass.textPrimary,
      fontWeight: FontWeight.w700,
      fontSize: 14,
    );
    final target = assignment;
    AssignmentRoute? current;
    final others = <String>[];
    var currentDone = 0;
    if (target != null) {
      for (final route in target.effectiveRoutes) {
        final completed =
            progress[RouteRoundProgress.key(target.assignmentId, route.routeId)]
                ?.completedRounds ??
            0;
        if (route.routeId == activeRouteId) {
          current = route;
          currentDone = completed;
        } else {
          others.add(
            '${route.routeName}: $completed/${route.expectedPatrolCount} putaran',
          );
        }
      }
    }
    final round = current == null
        ? ''
        : 'Putaran ${currentDone + 1}/${current.expectedPatrolCount} · ';

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  current?.routeName ?? 'Patroli berjalan',
                  style: title,
                ),
              ),
              if (target != null) Text(target.shiftName, style: muted),
            ],
          ),
          const SizedBox(height: 4),
          Text('$round$done/$total checkpoint', style: muted),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: total == 0 ? 0 : (done / total).clamp(0.0, 1.0),
          ),
          for (final line in others) ...[
            const SizedBox(height: 6),
            Text(line, style: muted),
          ],
        ],
      ),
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

/// Routes of the assignment in the active duty session, each with its target,
/// progress and a start/continue/repeat action. One route runs at a time.
class _RoutesPanel extends StatelessWidget {
  const _RoutesPanel({
    required this.assignment,
    required this.progress,
    required this.activeRouteId,
    required this.canStart,
    required this.onStartRoute,
  });

  final DutyAssignment assignment;
  final Map<String, RouteRoundProgress> progress;
  final String? activeRouteId;
  final bool canStart;
  final StartRouteCallback onStartRoute;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final routes = assignment.effectiveRoutes;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Rute penugasan',
            style: TextStyle(
              color: glass.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 6),
          if (routes.isEmpty)
            Text(
              'Tidak ada rute pada penugasan ini.',
              style: TextStyle(color: glass.textMuted, fontSize: 11.5),
            )
          else
            for (final route in routes) ...[
              _RouteRow(
                route: route,
                progress:
                    progress[RouteRoundProgress.key(
                      assignment.assignmentId,
                      route.routeId,
                    )] ??
                    const RouteRoundProgress(),
                activeRouteId: activeRouteId,
                canStart: canStart,
                onStart: () => onStartRoute(assignment, route),
              ),
              if (route != routes.last) const Divider(height: 14),
            ],
        ],
      ),
    );
  }
}

class _RouteRow extends StatelessWidget {
  const _RouteRow({
    required this.route,
    required this.progress,
    required this.activeRouteId,
    required this.canStart,
    required this.onStart,
  });

  final AssignmentRoute route;
  final RouteRoundProgress progress;
  final String? activeRouteId;
  final bool canStart;
  final VoidCallback onStart;

  Future<void> _confirmAndStart(BuildContext context) async {
    final nextRound = progress.completedRounds + 1;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Mulai patroli?'),
        content: Text(
          'Putaran $nextRound untuk ${route.routeName}. Pastikan Anda sudah siap berkeliling.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Mulai patroli'),
          ),
        ],
      ),
    );
    if (confirmed == true) onStart();
  }

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final isActive = activeRouteId == route.routeId;
    final otherActive = activeRouteId != null && !isActive;
    final targetReached =
        route.expectedPatrolCount > 0 &&
        progress.completedRounds >= route.expectedPatrolCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                route.routeName,
                style: TextStyle(
                  color: glass.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
              ),
            ),
            Text(
              '${progress.completedRounds}/${route.expectedPatrolCount} putaran',
              style: TextStyle(color: glass.textSecondary, fontSize: 11),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (canStart)
          Row(
            children: [
              Icon(Icons.lock_outline, size: 12, color: glass.textMuted),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Rute dan target dikunci karena tugas sudah dimulai.',
                  style: TextStyle(color: glass.textMuted, fontSize: 10.5),
                ),
              ),
            ],
          ),
        Row(
          children: [
            if (isActive)
              _Marker(label: 'Berjalan', color: glass.accentText)
            else if (targetReached)
              _Marker(label: 'Selesai', color: glass.success)
            else if (progress.inProgress)
              _Marker(label: 'Berjalan', color: glass.accentText),
            const Spacer(),
            if (!isActive && !targetReached)
              FilledButton.tonal(
                onPressed: canStart && !otherActive
                    ? () => _confirmAndStart(context)
                    : null,
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                child: const Text('Mulai patroli'),
              ),
          ],
        ),
      ],
    );
  }
}

class _Marker extends StatelessWidget {
  const _Marker({required this.label, required this.color});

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

class _ScheduleList extends StatelessWidget {
  const _ScheduleList({
    required this.schedules,
    required this.now,
    required this.selectedId,
    required this.progress,
    required this.canStart,
    required this.online,
    required this.onSelect,
    required this.onCheckIn,
  });

  final List<DutyAssignment> schedules;
  final DateTime now;
  final String? selectedId;
  final Map<String, RouteRoundProgress> progress;
  final bool canStart;
  final bool online;
  final ValueChanged<DutyAssignment> onSelect;
  final ValueChanged<DutyAssignment> onCheckIn;

  bool _targetReached(DutyAssignment assignment) {
    final routes = assignment.effectiveRoutes;
    if (routes.isEmpty) return false;
    return routes.every((route) {
      final entry =
          progress[RouteRoundProgress.key(assignment.assignmentId, route.routeId)] ??
          const RouteRoundProgress();
      return route.expectedPatrolCount > 0 &&
          entry.completedRounds >= route.expectedPatrolCount;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final schedule in schedules) ...[
          _ScheduleCard(
            assignment: schedule,
            status: deriveScheduleStatus(
              schedule,
              now,
              targetReached: _targetReached(schedule),
            ),
            selected: selectedId == schedule.assignmentId,
            progress: progress,
            canStart: canStart,
            online: online,
            onSelect: () => onSelect(schedule),
            onCheckIn: () => onCheckIn(schedule),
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
    required this.progress,
    required this.canStart,
    required this.online,
    required this.onSelect,
    required this.onCheckIn,
  });

  final DutyAssignment assignment;
  final ScheduleStatus status;
  final bool selected;
  final Map<String, RouteRoundProgress> progress;
  final bool canStart;
  final bool online;
  final VoidCallback onSelect;
  final VoidCallback onCheckIn;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final ready = status == ScheduleStatus.ready;
    final routes = assignment.effectiveRoutes;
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
                  assignment.routeLabel,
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
          const SizedBox(height: 6),
          for (final (index, route) in routes.indexed)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 11,
                    backgroundColor: glass.accent,
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          route.routeName,
                          style: TextStyle(
                            color: glass.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                          ),
                        ),
                        Text(
                          _routeProgressLabel(assignment, route),
                          style: TextStyle(
                            color: glass.textMuted,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (ready || selected) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: ready && canStart && online ? onCheckIn : null,
                child: const Text('Mulai tugas'),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              !ready
                  ? 'Di luar jendela waktu.'
                  : !canStart
                  ? 'Aktifkan presence terlebih dahulu.'
                  : !online
                  ? 'Mulai tugas memerlukan koneksi internet'
                  : 'Pastikan koneksi tersedia saat memulai tugas.',
              style: TextStyle(color: glass.textMuted, fontSize: 10.5),
            ),
          ],
        ],
      ),
    );
  }

  String _routeProgressLabel(DutyAssignment assignment, AssignmentRoute route) {
    final entry =
        progress[RouteRoundProgress.key(
          assignment.assignmentId,
          route.routeId,
        )] ??
        const RouteRoundProgress();
    final targetReached =
        route.expectedPatrolCount > 0 &&
        entry.completedRounds >= route.expectedPatrolCount;
    final suffix = targetReached ? ' · target tercapai' : '';
    return '${entry.completedRounds}/${route.expectedPatrolCount} putaran$suffix';
  }

  String _time(DateTime value) {
    final local = value.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
}
