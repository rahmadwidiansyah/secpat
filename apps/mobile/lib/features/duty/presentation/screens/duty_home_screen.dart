import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:secpat_mobile/core/security/secure_storage.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_assignment.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_session.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_bloc.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_event.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_state.dart';
import 'package:secpat_mobile/features/duty/presentation/screens/schedule_list_screen.dart';
import 'package:secpat_mobile/features/duty/presentation/widgets/duty_session_card.dart';
import 'package:secpat_mobile/features/patrol/presentation/screens/patrol_screen.dart';

class DutyHomeScreen extends StatefulWidget {
  const DutyHomeScreen({super.key});

  @override
  State<DutyHomeScreen> createState() => _DutyHomeScreenState();
}

class _DutyHomeScreenState extends State<DutyHomeScreen> {
  String? _guardUserId;
  String? _deviceId;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;

    final authState = context.read<AuthBloc>().state;
    if (authState is Authenticated) {
      _guardUserId = authState.user.id;
      _initialized = true;
      context.read<DutyBloc>().add(LoadSchedules(_guardUserId!));
    }
  }

  Future<void> _openScheduleList() async {
    final guardUserId = _guardUserId;
    if (guardUserId == null) return;

    var deviceId = _deviceId ?? '';
    try {
      final secureStorage = context.read<SecureStorage>();
      deviceId = await secureStorage.getServerDeviceId() ?? '';
      if (deviceId.isEmpty) {
        deviceId = await secureStorage.getOrCreateDeviceUuid();
      }
    } catch (_) {
      deviceId = 'device-$guardUserId';
    }
    _deviceId = deviceId;
    if (!mounted) return;

    await Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => ScheduleListScreen(
              guardUserId: guardUserId,
              deviceId: deviceId,
            ),
          ),
        )
        .then((_) {
      if (!mounted) return;
      context.read<DutyBloc>().add(LoadSchedules(guardUserId));
    });
  }

  Future<void> _confirmCheckOut(DutySession session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Check-out'),
        content: const Text('Akhiri sesi tugas ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Akhiri'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    context.read<DutyBloc>().add(CheckOutRequested(session.id));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sesi Tugas'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthBloc>().add(const LogoutRequested()),
            tooltip: 'Keluar',
          ),
        ],
      ),
      body: BlocListener<DutyBloc, DutyState>(
        listener: (context, state) {
          if (state is DutyError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            );
          } else if (state is DutyActive) {
            // Refresh today's assignments so the active schedule + route are
            // known before starting patrol.
            if (_guardUserId != null) {
              context.read<DutyBloc>().add(LoadSchedules(_guardUserId!));
            }
          }
        },
        child: BlocBuilder<DutyBloc, DutyState>(
          builder: (context, state) {
            return switch (state) {
              DutyInitial() || DutyLoading() => _buildLoading(),
              SchedulesLoaded(
                schedules: final schedules,
                activeDutySession: final activeDutySession,
              ) =>
                activeDutySession != null
                    ? _buildActive(activeDutySession, schedules)
                    : _buildIdle(schedules),
              DutyNotStarted() => _buildIdle(const []),
              DutyCheckInProgress() =>
                _buildProgress('Memproses check-in...'),
              DutyActive(dutySession: final session) =>
                _buildActive(session, const []),
              DutyCheckOutProgress() =>
                _buildProgress('Memproses check-out...'),
              DutyCompleted(dutySession: final session) =>
                _buildCompleted(session),
              DutyError(message: final message) => _buildError(message),
            };
          },
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return const Center(child: CircularProgressIndicator());
  }

  Widget _buildProgress(String message) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(message),
        ],
      ),
    );
  }

  Widget _buildIdle(List<DutyAssignment> schedules) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.schedule_outlined,
              size: 80,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 24),
            Text(
              'Belum Memulai Tugas',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              schedules.isEmpty
                  ? 'Tidak ada jadwal tugas hari ini.'
                  : 'Ada ${schedules.length} jadwal tugas hari ini.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: _openScheduleList,
              icon: const Icon(Icons.event_note_outlined),
              label: const Text('Lihat Jadwal Hari Ini'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActive(DutySession session, List<DutyAssignment> schedules) {
    DutyAssignment? assignment;
    for (final schedule in schedules) {
      if (schedule.assignmentId == session.assignmentId) {
        assignment = schedule;
        break;
      }
    }

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        DutySessionCard(session: session),
        const SizedBox(height: 16),
        if (schedules.isNotEmpty)
          Card(
            child: ListTile(
              leading: const Icon(Icons.event_note_outlined),
              title: Text('${schedules.length} jadwal hari ini'),
              subtitle: Text(
                schedules.map((s) => s.routeName).join(', '),
              ),
            ),
          ),
        const SizedBox(height: 24),
        Builder(
          builder: (context) {
            final selected = assignment;
            return FilledButton.icon(
              onPressed: selected == null
                  ? null
                  : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PatrolScreen(
                            dutySessionId: session.id,
                            guardUserId: session.guardUserId,
                            assignmentId: selected.assignmentId,
                            routeId: selected.routeId,
                            routeVersion: selected.routeVersion,
                            sequenceMode: selected.sequenceMode,
                          ),
                        ),
                      ),
              icon: const Icon(Icons.route),
              label: Text(
                selected == null ? 'Memuat data rute...' : 'Mulai Patroli',
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _confirmCheckOut(session),
          icon: const Icon(Icons.logout),
          label: const Text('Selesai Tugas (Check-out)'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
        ),
      ],
    );
  }

  Widget _buildCompleted(DutySession session) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_outline,
              size: 80,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 24),
            Text(
              'Tugas Selesai',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            DutySessionCard(session: session),
            const SizedBox(height: 16),
            Text(
              'Check-out: ${_formatDateTime(session.checkOutDeviceAt)}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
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
              onPressed: _guardUserId == null
                  ? null
                  : () => context
                      .read<DutyBloc>()
                      .add(LoadSchedules(_guardUserId!)),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return '-';
    return DateFormat('dd MMM yyyy, HH:mm:ss').format(dateTime.toLocal());
  }
}
