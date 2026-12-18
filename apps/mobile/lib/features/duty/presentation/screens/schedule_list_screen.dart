import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_assignment.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_bloc.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_event.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_state.dart';
import 'package:secpat_mobile/core/widgets/app_state_views.dart';
import 'package:secpat_mobile/core/widgets/status_chip.dart';
import 'package:secpat_mobile/core/widgets/glass_card.dart';

class ScheduleListScreen extends StatefulWidget {
  const ScheduleListScreen({
    super.key,
    required this.guardUserId,
    required this.deviceId,
  });

  final String guardUserId;
  final String deviceId;

  @override
  State<ScheduleListScreen> createState() => _ScheduleListScreenState();
}

class _ScheduleListScreenState extends State<ScheduleListScreen> {
  @override
  void initState() {
    super.initState();
    context.read<DutyBloc>().add(LoadSchedules(widget.guardUserId));
  }

  Future<void> _confirmCheckIn(DutyAssignment schedule) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Check-in'),
        content: Text('Mulai tugas untuk ${schedule.routeLabel}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Mulai'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    context.read<DutyBloc>().add(CheckInRequested(
          assignmentId: schedule.assignmentId,
          guardUserId: widget.guardUserId,
          deviceId: widget.deviceId,
        ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Jadwal Hari Ini')),
      body: BlocListener<DutyBloc, DutyState>(
        listener: (context, state) {
          if (state is DutyActive) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Check-in berhasil.')),
            );
            Navigator.of(context).maybePop();
          } else if (state is DutyError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            );
          }
        },
        child: BlocBuilder<DutyBloc, DutyState>(
          builder: (context, state) {
            return switch (state) {
              DutyLoading() =>
                const LoadingList(message: 'Memuat jadwal hari ini...'),
              SchedulesLoaded(schedules: final schedules) =>
                _buildList(schedules),
              DutyError(message: final message) => ErrorView(
                  message: message,
                  onRetry: () => context
                      .read<DutyBloc>()
                      .add(LoadSchedules(widget.guardUserId)),
                ),
              _ => const LoadingList(message: 'Menyiapkan jadwal...'),
            };
          },
        ),
      ),
    );
  }

  Widget _buildList(List<DutyAssignment> schedules) {
    if (schedules.isEmpty) {
      return EmptyView(
        title: 'Tidak ada jadwal hari ini',
        message: 'Jadwal yang sudah dipublikasikan akan muncul di sini.',
        action: FilledButton.tonalIcon(
          onPressed: () =>
              context.read<DutyBloc>().add(LoadSchedules(widget.guardUserId)),
          icon: const Icon(Icons.refresh),
          label: const Text('Muat ulang'),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: schedules.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final schedule = schedules[index];
        return _ScheduleCard(
          schedule: schedule,
          onCheckIn: schedule.canCheckInAt(DateTime.now()) &&
                  schedule.isActive
              ? () => _confirmCheckIn(schedule)
              : null,
        );
      },
    );
  }


}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({required this.schedule, this.onCheckIn});

  final DutyAssignment schedule;
  final VoidCallback? onCheckIn;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final timeFormat = DateFormat('HH:mm');

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    schedule.routeLabel,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                StatusChip(
                  label: schedule.isActive
                      ? 'Aktif'
                      : _assignmentLabel(schedule.assignmentStatus),
                  status: schedule.isActive
                      ? AppStatus.success
                      : AppStatus.neutral,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${schedule.shiftName} • '
              '${timeFormat.format(schedule.windowStartAt.toLocal())} - '
              '${timeFormat.format(schedule.windowEndAt.toLocal())}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Target ${schedule.totalExpectedPatrolCount} putaran',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onCheckIn,
                icon: const Icon(Icons.login),
                label: Text(
                  onCheckIn == null ? 'Di luar jendela check-in' : 'Check-in',
                ),
              ),
            ),
          ],
        ),
    );
  }
}

String _assignmentLabel(String status) => switch (status) {
      'assigned' => 'Ditugaskan',
      'accepted' => 'Diterima',
      'completed' => 'Selesai',
      'cancelled' => 'Dibatalkan',
      _ => status,
    };
