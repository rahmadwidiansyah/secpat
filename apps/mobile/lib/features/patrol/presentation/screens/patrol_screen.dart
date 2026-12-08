import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_bloc.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_state.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_event.dart' as domain_patrol;
import 'package:secpat_mobile/features/patrol/domain/entities/route_checkpoint.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_bloc.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_event.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_state.dart';
import 'package:secpat_mobile/features/patrol/presentation/widgets/qr_scanner_widget.dart';

class PatrolScreen extends StatefulWidget {
  const PatrolScreen({
    super.key,
    this.dutySessionId,
    this.guardUserId,
    this.assignmentId,
    this.routeId,
    this.routeVersion,
    this.sequenceMode,
  });

  /// When provided (e.g. opened from the active duty home), patrol starts
  /// against this real assignment instead of derived placeholders.
  final String? dutySessionId;
  final String? guardUserId;
  final String? assignmentId;
  final String? routeId;
  final int? routeVersion;
  final String? sequenceMode;

  @override
  State<PatrolScreen> createState() => _PatrolScreenState();
}

class _PatrolScreenState extends State<PatrolScreen> {
  String? _guardUserId;
  String? _dutySessionId;
  String? _assignmentId;
  String? _routeId;
  int? _routeVersion;
  String? _sequenceMode;

  @override
  void initState() {
    super.initState();
    _loadAuthInfo();
    _maybeResolveFromDuty();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeResolveFromDuty();
  }

  void _loadAuthInfo() {
    _dutySessionId = widget.dutySessionId;
    _assignmentId = widget.assignmentId;
    _routeId = widget.routeId;
    _routeVersion = widget.routeVersion;
    _sequenceMode = widget.sequenceMode;

    final authState = context.read<AuthBloc>().state;
    _guardUserId = widget.guardUserId ??
        (authState is Authenticated ? authState.user.id : null);
  }

  /// Fills in any context not explicitly passed from the currently active
  /// duty session in [DutyBloc] (used when opened from the Patroli tab).
  void _maybeResolveFromDuty() {
    if (_dutySessionId != null &&
        _assignmentId != null &&
        _routeId != null &&
        _routeVersion != null &&
        _sequenceMode != null) {
      return;
    }

    final dutyState = context.read<DutyBloc>().state;
    if (dutyState is! SchedulesLoaded) return;

    final active = dutyState.activeDutySession;
    if (active == null) return;

    _dutySessionId ??= active.id;
    _assignmentId ??= active.assignmentId;

    for (final schedule in dutyState.schedules) {
      if (schedule.assignmentId == active.assignmentId) {
        _routeId ??= schedule.routeId;
        _routeVersion ??= schedule.routeVersion;
        _sequenceMode ??= schedule.sequenceMode;
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sesi Patroli'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              context.read<AuthBloc>().add(const LogoutRequested());
            },
            tooltip: 'Keluar',
          ),
        ],
      ),
      body: BlocListener<DutyBloc, DutyState>(
        listener: (context, state) {
          if (mounted) {
            setState(() {
              _maybeResolveFromDuty();
            });
          }
        },
        child: BlocListener<PatrolBloc, PatrolState>(
        listener: (context, state) {
          if (state is PatrolError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            );
          }
        },
        child: BlocBuilder<PatrolBloc, PatrolState>(
          builder: (context, state) {
            return switch (state) {
              PatrolInitial() => _buildNotStarted(),
              PatrolLoading() => _buildLoading(),
              PatrolNotStarted() => _buildNotStarted(),
              PatrolStartProgress() => _buildStartProgress(),
              PatrolActive(
                patrolSession: final session,
                routeCheckpoints: final checkpoints,
                completedEvents: final events,
              ) =>
                  _buildActive(session, checkpoints, events),
              PatrolCompleteProgress() => _buildCompleteProgress(),
              PatrolCompleted(patrolSession: final session) =>
                  _buildCompleted(session),
              PatrolError(message: final message) => _buildError(message),
              RouteCheckpointsLoadedState(routeCheckpoints: final checkpoints) =>
                  _buildRouteCheckpoints(checkpoints),
              PatrolScanning() => _buildLoading(),
              PatrolScanResultState(
                session: final session,
                routeCheckpoints: final checkpoints,
                completedEvents: final events,
              ) =>
                  _buildActive(session, checkpoints, events),
            };
          },
        ),
        ),
      ),
    );
  }

  Widget _buildNotStarted() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.directions_walk_outlined,
              size: 80,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 24),
            Text(
              'Belum Memulai Patroli',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Tekan tombol di bawah untuk memulai sesi patroli.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: _guardUserId != null &&
                      _dutySessionId != null &&
                      _assignmentId != null &&
                      _routeId != null &&
                      _routeVersion != null &&
                      _sequenceMode != null
                  ? () => context.read<PatrolBloc>().add(StartPatrolRequested(
                        dutySessionId: _dutySessionId!,
                        guardUserId: _guardUserId!,
                        assignmentId: _assignmentId!,
                        routeId: _routeId!,
                        routeVersion: _routeVersion!,
                        sequenceMode: _sequenceMode!,
                      ))
                  : null,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Mulai Patroli', style: TextStyle(fontSize: 16)),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return const Center(child: CircularProgressIndicator());
  }

  Widget _buildStartProgress() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Memulai sesi patroli...'),
        ],
      ),
    );
  }

  Widget _buildActive(
    PatrolSession session,
    List<RouteCheckpoint> checkpoints,
    List<domain_patrol.PatrolEvent> events,
  ) {
    return Column(
      children: [
        // Header with session info
        Card(
          margin: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.circle,
                      size: 12,
                      color: Colors.green,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Patroli Aktif',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                    ),
                    const Spacer(),
                    Text(
                      'Run #${session.runNumber}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Mode: ${session.sequenceModeSnapshot == 'fixed' ? 'Terurut (Fixed)' : 'Fleksibel (Flexible)'}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),

        // Progress indicator
        if (checkpoints.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: LinearProgressIndicator(
              value: checkpoints.where((c) => c.isRequired).isEmpty
                  ? 0
                  : checkpoints
                          .where((c) => c.isRequired)
                          .where((c) => events.any((e) => e.checkpointId == c.checkpointId))
                          .length /
                      checkpoints.where((c) => c.isRequired).length,
              backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(
                Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'Checkpoint: ${events.where((e) => checkpoints.where((c) => c.isRequired).any((c) => c.checkpointId == e.checkpointId)).length} / ${checkpoints.where((c) => c.isRequired).length}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],

        // Checkpoint list
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: checkpoints.length,
            itemBuilder: (context, index) {
              final rc = checkpoints[index];
              final isCompleted = events.any((e) => e.checkpointId == rc.checkpointId);
              final isNext = checkpoints.indexWhere((c) => c.checkpointId == rc.checkpointId) ==
                  checkpoints.indexWhere((c) => !events.any((e) => e.checkpointId == c.checkpointId) && c.isRequired);

              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                color: isCompleted
                    ? Colors.green.withValues(alpha: 0.1)
                    : isNext
                        ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3)
                        : null,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isCompleted
                        ? Colors.green
                        : isNext
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.surfaceContainerHighest,
                    child: isCompleted
                        ? const Icon(Icons.check, color: Colors.white)
                        : Text(
                            rc.sequenceOrder.toString(),
                            style: TextStyle(
                              color: isNext ? Colors.white : Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                  title: Text(
                    'Checkpoint ${rc.sequenceOrder}: ${rc.checkpointId}',
                    style: TextStyle(
                      fontWeight: isNext ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (rc.photoRequired)
                        Chip(
                          label: const Text('Foto'),
                          avatar: const Icon(Icons.camera_alt, size: 16),
                          backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                        ),
                      if (rc.isRequired)
                        Chip(
                          label: const Text('Wajib'),
                          avatar: const Icon(Icons.star, size: 16),
                          backgroundColor: Theme.of(context).colorScheme.errorContainer,
                        ),
                    ],
                  ),
                  trailing: isCompleted
                      ? const Icon(Icons.check_circle, color: Colors.green)
                      : FilledButton(
                          onPressed: () => _showCheckpointDialog(rc, session),
                          child: const Text('Scan'),
                        ),
                  onTap: () => _showCheckpointDialog(rc, session),
                ),
              );
            },
          ),
        ),

        // Complete patrol button
        Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: checkpoints.where((c) => c.isRequired).every((c) => events.any((e) => e.checkpointId == c.checkpointId))
                ? () => context.read<PatrolBloc>().add(CompletePatrolRequested(session.id))
                : null,
            icon: const Icon(Icons.flag),
            label: const Text('Selesai Patroli', style: TextStyle(fontSize: 16)),
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
              backgroundColor: Theme.of(context).colorScheme.secondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCompleteProgress() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Menyelesaikan patroli...'),
        ],
      ),
    );
  }

  Widget _buildCompleted(PatrolSession session) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.flag_circle_outlined,
              size: 80,
              color: Colors.green,
            ),
            const SizedBox(height: 24),
            Text(
              'Patroli Selesai',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildInfoRow('ID Sesi', session.id),
                    _buildInfoRow('Mulai', _formatDateTime(session.startedAtDevice)),
                    _buildInfoRow('Selesai', _formatDateTime(session.completedAtDevice)),
                    _buildInfoRow('Mode', session.sequenceModeSnapshot),
                    _buildInfoRow('Run', '#${session.runNumber}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            TextButton(
              onPressed: () {
                // Navigate back to duty screen
              },
              child: const Text('Kembali ke Tugas'),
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
              'Terjadi Kesalahan',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.error,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () {
                if (_guardUserId != null) {
                  context.read<PatrolBloc>().add(ActivePatrolSessionLoaded(_guardUserId!));
                }
              },
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRouteCheckpoints(List<RouteCheckpoint> checkpoints) {
    return Scaffold(
      appBar: AppBar(title: const Text('Checkpoint Rute')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: checkpoints.length,
        itemBuilder: (context, index) {
          final rc = checkpoints[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(child: Text(rc.sequenceOrder.toString())),
              title: Text('Checkpoint ${rc.sequenceOrder}: ${rc.checkpointId}'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (rc.photoRequired)
                    const Chip(label: Text('Foto')),
                  if (rc.isRequired)
                    const Chip(label: Text('Wajib')),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return '-';
    return '${dateTime.day.toString().padLeft(2, '0')}/${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  void _showCheckpointDialog(RouteCheckpoint rc, PatrolSession session) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Checkpoint ${rc.sequenceOrder}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Checkpoint ID: ${rc.checkpointId}'),
            if (rc.photoRequired) const Text('Foto diperlukan'),
            if (rc.isRequired) const Text('Checkpoint wajib'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              _navigateToScanner(rc, session);
            },
            child: const Text('Scan QR'),
          ),
        ],
      ),
    );
  }

  void _navigateToScanner(RouteCheckpoint rc, PatrolSession session) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => QrScannerScreen(
          session: session,
          routeCheckpoint: rc,
        ),
      ),
    );
  }
}