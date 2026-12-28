import 'package:secpat_mobile/core/navigation/slide_page_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:secpat_mobile/core/utils/indonesian_date.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_bloc.dart';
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
import 'package:secpat_mobile/core/widgets/app_state_views.dart';
import 'package:secpat_mobile/core/widgets/glass_card.dart';
import 'package:secpat_mobile/core/widgets/page_header.dart';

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
          SlidePageRoute<void>(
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

    HapticFeedback.mediumImpact();
    context.read<DutyBloc>().add(CheckOutRequested(session.id));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocListener<DutyBloc, DutyState>(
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
                DutyCheckInProgress() => _buildProgress(
                  'Memproses check-in...',
                ),
                DutyActive(dutySession: final session) => _buildActive(
                  session,
                  const [],
                ),
                DutyCheckOutProgress() => _buildProgress(
                  'Memproses check-out...',
                ),
                DutyCompleted(dutySession: final session) => _buildCompleted(
                  session,
                ),
                DutyError(message: final message) => _buildError(message),
              };
            },
          ),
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
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        PageHeader(
          title: 'Sesi Tugas',
          subtitle: 'Check-in, jadwal, dan patroli hari ini',
          actions: [
            IconButton(
              tooltip: 'Jadwal Hari Ini',
              onPressed: _openScheduleList,
              icon: const Icon(Icons.calendar_today_outlined, size: 18),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GlassCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Icon(
                  Icons.schedule_outlined,
                  size: 64,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 20),
                Text(
                  'Belum Memulai Tugas',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  schedules.isEmpty
                      ? 'Tidak ada jadwal tugas hari ini.'
                      : 'Ada ${schedules.length} jadwal tugas hari ini.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _openScheduleList,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: const Icon(Icons.event_note_outlined),
                  label: const Text('Lihat Jadwal Hari Ini'),
                ),
              ],
            ),
          ),
        ),
      ],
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

    String time(DateTime value) =>
        TimeOfDay.fromDateTime(value.toLocal()).format(context);

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        PageHeader(
          title: 'Sesi Tugas',
          subtitle: 'Ringkasan tugas dan aksi patroli',
          actions: [
            IconButton(
              tooltip: 'Jadwal Hari Ini',
              onPressed: _openScheduleList,
              icon: const Icon(Icons.calendar_today_outlined, size: 18),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: DutySessionCard(session: session),
        ),
        const SizedBox(height: 16),
        if (assignment != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Jadwal saat ini',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text('${assignment.routeLabel} · ${assignment.shiftName}'),
                  const SizedBox(height: 4),
                  Text(
                    '${time(assignment.windowStartAt)} – ${time(assignment.windowEndAt)}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (schedules.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: GlassCard(
              padding: EdgeInsets.zero,
              onTap: _openScheduleList,
              child: ListTile(
                leading: const Icon(Icons.event_note_outlined),
                title: Text('${schedules.length} jadwal hari ini'),
                subtitle: Text(schedules.map((s) => s.routeLabel).join(', ')),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
          ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (assignment == null)
                FilledButton.icon(
                  onPressed: null,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  icon: const Icon(Icons.route),
                  label: const Text(
                    'Memuat data rute...',
                    style: TextStyle(fontSize: 16),
                  ),
                )
              else
                for (final route in assignment.effectiveRoutes) ...[
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      SlidePageRoute<void>(
                        builder: (_) => PatrolScreen(
                          dutySessionId: session.id,
                          guardUserId: session.guardUserId,
                          assignmentId: assignment!.assignmentId,
                          routeId: route.routeId,
                          routeVersion: route.routeVersion,
                          sequenceMode: route.sequenceMode,
                        ),
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    icon: const Icon(Icons.route),
                    label: Text(
                      'Mulai ${route.routeName}',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              const SizedBox(height: 32),
              const Divider(),
              const SizedBox(height: 8),
              Text(
                'Zona berbahaya',
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _confirmCheckOut(session),
                icon: const Icon(Icons.logout),
                label: const Text('Selesai Tugas (Check-out)'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                  side: BorderSide(color: Theme.of(context).colorScheme.error),
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCompleted(DutySession session) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const PageHeader(
          title: 'Sesi Tugas',
          subtitle: 'Tugas hari ini selesai',
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GlassCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Icon(
                  Icons.check_circle_outline,
                  size: 64,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'Tugas Selesai',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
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
        ),
      ],
    );
  }

  Widget _buildError(String message) {
    return ErrorView(
      message: message,
      onRetry: _guardUserId == null
          ? null
          : () => context.read<DutyBloc>().add(LoadSchedules(_guardUserId!)),
    );
  }

  String _formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return '-';
    return formatIndonesianDate(
      dateTime.toLocal(),
      pattern: 'dd MMM yyyy, HH:mm:ss',
    );
  }
}
