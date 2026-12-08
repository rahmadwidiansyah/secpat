import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_assignment.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_bloc.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_event.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_state.dart';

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
        content: Text('Mulai tugas untuk ${schedule.routeName}?'),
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
              DutyLoading() => const Center(child: CircularProgressIndicator()),
              SchedulesLoaded(schedules: final schedules) =>
                _buildList(schedules),
              DutyError(message: final message) => _buildError(message),
              _ => const Center(child: CircularProgressIndicator()),
            };
          },
        ),
      ),
    );
  }

  Widget _buildList(List<DutyAssignment> schedules) {
    if (schedules.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.event_busy_outlined,
                size: 64,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                'Tidak ada jadwal hari ini.',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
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
                  schedule.assignmentStatus == 'active'
              ? () => _confirmCheckIn(schedule)
              : null,
        );
      },
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => context
                  .read<DutyBloc>()
                  .add(LoadSchedules(widget.guardUserId)),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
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

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    schedule.routeName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                Chip(
                  label: Text(schedule.assignmentStatus == 'active'
                      ? 'Aktif'
                      : schedule.assignmentStatus),
                  visualDensity: VisualDensity.compact,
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
              'Target ${schedule.expectedPatrolCount} putaran',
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
      ),
    );
  }
}
