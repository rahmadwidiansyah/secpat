import 'package:secpat_mobile/core/emergency/emergency_action_button.dart';
import 'package:secpat_mobile/core/navigation/slide_page_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_bloc.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_state.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_event.dart'
    as domain_patrol;
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_finding.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/route_checkpoint.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_bloc.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_event.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_state.dart';
import 'package:secpat_mobile/features/patrol/presentation/widgets/finding_form_sheet.dart';
import 'package:secpat_mobile/features/patrol/presentation/widgets/qr_scanner_widget.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/core/widgets/glass_card.dart';
import 'package:secpat_mobile/core/widgets/status_chip.dart';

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
    _guardUserId =
        widget.guardUserId ??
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
          const EmergencyActionButton(),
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
                  findings: final findings,
                ) =>
                  _buildActive(session, checkpoints, events, findings),
                PatrolCompleteProgress() => _buildCompleteProgress(),
                PatrolCompleted(patrolSession: final session) =>
                  _buildCompleted(session),
                PatrolError(message: final message) => _buildError(message),
                RouteCheckpointsLoadedState(
                  routeCheckpoints: final checkpoints,
                ) =>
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
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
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
              onPressed:
                  _guardUserId != null &&
                      _dutySessionId != null &&
                      _assignmentId != null &&
                      _routeId != null &&
                      _routeVersion != null &&
                      _sequenceMode != null
                  ? () => context.read<PatrolBloc>().add(
                      StartPatrolRequested(
                        dutySessionId: _dutySessionId!,
                        guardUserId: _guardUserId!,
                        assignmentId: _assignmentId!,
                        routeId: _routeId!,
                        routeVersion: _routeVersion!,
                        sequenceMode: _sequenceMode!,
                      ),
                    )
                  : null,
              icon: const Icon(Icons.play_arrow),
              label: const Text(
                'Mulai Patroli',
                style: TextStyle(fontSize: 16),
              ),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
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
    List<domain_patrol.PatrolEvent> events, [
    List<PatrolFinding> findings = const [],
  ]) {
    final glass = GlassColors.of(context);
    final requiredCheckpoints = checkpoints
        .where((checkpoint) => checkpoint.isRequired)
        .toList();
    final completedCount = requiredCheckpoints
        .where(
          (checkpoint) => events.any(
            (event) => event.checkpointId == checkpoint.checkpointId,
          ),
        )
        .length;
    final nextCheckpointIndex = checkpoints.indexWhere(
      (checkpoint) =>
          checkpoint.isRequired &&
          !events.any((event) => event.checkpointId == checkpoint.checkpointId),
    );

    return Column(
      children: [
        // Header with session info
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const StatusChip(
                      label: 'Patroli Aktif',
                      status: AppStatus.success,
                      icon: Icons.radio_button_checked,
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
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                minHeight: 8,
                value: requiredCheckpoints.isEmpty
                    ? 0
                    : completedCount / requiredCheckpoints.length,
                backgroundColor: glass.border,
                valueColor: AlwaysStoppedAnimation<Color>(glass.success),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Progres checkpoint wajib',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: glass.textSecondary),
                  ),
                ),
                Text(
                  '$completedCount / ${requiredCheckpoints.length}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: glass.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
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
              final isCompleted = events.any(
                (event) => event.checkpointId == rc.checkpointId,
              );
              final isNext = index == nextCheckpointIndex;

              return Padding(
                padding: EdgeInsets.only(
                  bottom: index == checkpoints.length - 1 ? 0 : 8,
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 32,
                        child: Column(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isCompleted
                                    ? glass.successBg
                                    : isNext
                                    ? glass.textPrimary
                                    : glass.elevated,
                                border: Border.all(
                                  color: isCompleted
                                      ? glass.success.withValues(alpha: 0.3)
                                      : glass.border,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: isCompleted
                                  ? Icon(
                                      Icons.check,
                                      size: 16,
                                      color: glass.success,
                                    )
                                  : Text(
                                      '${rc.sequenceOrder}',
                                      style: TextStyle(
                                        color: isNext
                                            ? glass.canvas
                                            : glass.textMuted,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                            ),
                            if (index < checkpoints.length - 1)
                              Expanded(
                                child: Container(
                                  width: 2,
                                  margin: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  color: isCompleted
                                      ? glass.success.withValues(alpha: 0.7)
                                      : glass.border,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: GlassCard(
                          padding: EdgeInsets.zero,
                          elevated: isNext,
                          child: ListTile(
                            title: Text(
                              'Checkpoint ${rc.sequenceOrder}: ${rc.displayName}',
                              style: TextStyle(
                                fontWeight: isNext
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (rc.photoRequired)
                                  const Padding(
                                    padding: EdgeInsets.only(bottom: 4),
                                    child: StatusChip(
                                      label: 'Foto',
                                      status: AppStatus.info,
                                      icon: Icons.camera_alt_outlined,
                                    ),
                                  ),
                                if (rc.isRequired)
                                  const StatusChip(
                                    label: 'Wajib',
                                    status: AppStatus.warning,
                                    icon: Icons.star_outline,
                                  ),
                              ],
                            ),
                            trailing: isCompleted
                                ? Icon(Icons.check_circle, color: glass.success)
                                : FilledButton(
                                    onPressed: () =>
                                        _showCheckpointDialog(rc, session),
                                    child: const Text('Scan'),
                                  ),
                            onTap: () => _showCheckpointDialog(rc, session),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Manual finding outside a checkpoint
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: OutlinedButton.icon(
            onPressed: () => _recordFinding(session),
            icon: const Icon(Icons.report_problem_outlined),
            label: Text(
              findings.isEmpty
                  ? 'Catat Temuan'
                  : 'Catat Temuan (${findings.length} tercatat)',
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
            ),
          ),
        ),

        // Complete patrol button
        Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed:
                checkpoints
                    .where((c) => c.isRequired)
                    .every(
                      (c) =>
                          events.any((e) => e.checkpointId == c.checkpointId),
                    )
                ? () => context.read<PatrolBloc>().add(
                    CompletePatrolRequested(session.id),
                  )
                : null,
            icon: const Icon(Icons.flag),
            label: const Text(
              'Selesai Patroli',
              style: TextStyle(fontSize: 16),
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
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
            Icon(Icons.flag_circle_outlined, size: 80, color: Colors.green),
            const SizedBox(height: 24),
            Text(
              'Patroli Selesai',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold, color: Colors.green),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            GlassCard(
              child: Column(
                children: [
                  _buildInfoRow(
                    'Status',
                    session.status == 'completed' ? 'Selesai' : session.status,
                  ),
                  _buildInfoRow(
                    'Mulai',
                    _formatDateTime(session.startedAtDevice),
                  ),
                  _buildInfoRow(
                    'Selesai',
                    _formatDateTime(session.completedAtDevice),
                  ),
                  _buildInfoRow(
                    'Mode',
                    session.sequenceModeSnapshot == 'fixed'
                        ? 'Urutan tetap'
                        : 'Fleksibel',
                  ),
                  _buildInfoRow('Putaran', '#${session.runNumber}'),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: const Text('Detail teknis'),
                    children: [
                      ListTile(
                        dense: true,
                        title: const Text('ID sesi'),
                        subtitle: SelectableText(session.id),
                      ),
                      ListTile(
                        dense: true,
                        title: const Text('ID rute'),
                        subtitle: SelectableText(session.routeId),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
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
                  context.read<PatrolBloc>().add(
                    ActivePatrolSessionLoaded(_guardUserId!),
                  );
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
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlassCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: CircleAvatar(child: Text(rc.sequenceOrder.toString())),
                title: Text(
                  'Checkpoint ${rc.sequenceOrder}: ${rc.displayName}',
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (rc.photoRequired) const Chip(label: Text('Foto')),
                    if (rc.isRequired) const Chip(label: Text('Wajib')),
                  ],
                ),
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
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w500),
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

  Future<void> _recordFinding(
    PatrolSession session, {
    String? checkpointId,
    String? checkpointLabel,
  }) async {
    final draft = await showFindingFormSheet(
      context,
      title: 'Catat Temuan',
      subtitle: checkpointLabel,
    );
    if (draft == null || !mounted) return;
    context.read<PatrolBloc>().add(RecordFindingRequested(
          patrolSessionId: session.id,
          checkpointId: checkpointId,
          note: draft.note,
          urgency: draft.urgency,
          handlingStatus: draft.handlingStatus,
          resolutionNote: draft.resolutionNote,
          occurredAt: DateTime.now(),
          photos: draft.photos,
          resolutionPhotos: draft.resolutionPhotos,
        ));
  }

  void _showCheckpointDialog(RouteCheckpoint rc, PatrolSession session) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Checkpoint ${rc.sequenceOrder}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Checkpoint: ${rc.displayName}'),
            if (rc.checkpointCode != null) Text('Kode: ${rc.checkpointCode}'),
            if (rc.photoRequired) const Text('Foto diperlukan'),
            if (rc.isRequired) const Text('Checkpoint wajib'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _recordFinding(
                session,
                checkpointId: rc.checkpointId,
                checkpointLabel:
                    'Checkpoint ${rc.sequenceOrder}: ${rc.displayName}',
              );
            },
            child: const Text('Catat Temuan'),
          ),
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
      SlidePageRoute(
        builder: (context) =>
            QrScannerScreen(session: session, routeCheckpoint: rc),
      ),
    );
  }
}
