import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/database/app_database.dart'
    hide AssignmentRoute, SyncState;
import '../../../../core/notifications/incident_deep_links.dart';
import '../../../../core/security/secure_storage.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../duty/presentation/bloc/duty_bloc.dart';
import '../../../duty/presentation/bloc/duty_event.dart';
import '../../../duty/presentation/bloc/duty_state.dart';
import '../../../incident/presentation/bloc/incident_bloc.dart';
import '../../../incident/domain/repositories/incident_repository.dart';
import '../../../incident/presentation/screens/incident_feed_screen.dart';
import '../../../incident/presentation/screens/incident_report_screen.dart';
import '../../../incident/presentation/widgets/incident_detail_error.dart';
import '../../../incident/presentation/widgets/incident_detail_sheet.dart';
import '../../../notifications/domain/app_notification.dart';
import '../../../notifications/presentation/screens/notifications_screen.dart';
import '../../../recap/domain/performance_recap.dart';
import '../../../recap/presentation/screens/recap_screen.dart';
import '../../../recap/presentation/screens/targets_screen.dart';
import '../../../site/presentation/screens/site_hub_screen.dart';
import '../../../map/data/site_map_repository.dart';
import '../../../map/data/satellite_tile_loader.dart';
import '../../../map/domain/map_models.dart';
import '../../../map/domain/site_layout.dart';
import '../../../map/presentation/screens/map_tab.dart';
import '../../../map/presentation/site_map_controller.dart';
import '../../../patrol/domain/entities/patrol_session.dart' as patrol_entity;
import '../../../patrol/domain/entities/route_checkpoint.dart' as patrol_entity;
import '../../../patrol/presentation/bloc/patrol_bloc.dart';
import '../../../patrol/presentation/bloc/patrol_event.dart' hide PatrolEvent;
import '../../../patrol/presentation/bloc/patrol_state.dart';
import '../../../patrol/presentation/widgets/qr_scanner_widget.dart';
import '../../../presence/data/presence_repository.dart';
import '../../../duty/domain/entities/duty_assignment.dart';
import '../../../duty/presentation/screens/duty_home_screen.dart';
import '../../../sync/presentation/bloc/sync_bloc.dart';
import '../../../sync/presentation/screens/sync_center_screen.dart';
import '../../../tasks/domain/route_round_progress.dart';
import '../../../tasks/domain/task_history.dart';
import '../../../tasks/presentation/screens/task_history_screen.dart';
import '../../../tasks/presentation/screens/tasks_tab.dart';
import 'profile_screen.dart';
import '../widgets/identity_header.dart';
import '../widgets/main_drawer.dart';
import '../widgets/shell_top_tabs.dart';
import '../widgets/sync_banner.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, this.database, this.deepLinks});

  /// Optional so widget tests can mount the shell without a database; the map
  /// then renders an empty schematic.
  final AppDatabase? database;

  /// Notification taps carry an incident id; the shell consumes it once it is
  /// mounted and authenticated.
  final IncidentDeepLinks? deepLinks;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  late final SiteMapController _mapController;
  SiteMapRepository? _mapRepository;

  StreamSubscription<PatrolState>? _patrolSub;
  StreamSubscription<DutyState>? _dutySub;
  StreamSubscription<Map<String, dynamic>>? _positionSub;
  StreamSubscription<SyncState>? _syncSub;
  StreamSubscription<String>? _deepLinkSub;
  SyncStatus? _lastSyncStatus;

  int _selectedIndex = 1;
  bool _tasksBuilt = true;
  String? _bootstrappedUserId;
  Stream<Map<String, RouteRoundProgress>>? _roundsStream;
  String? _roundsUserId;
  String? _roundsDutyId;
  bool _onDuty = false;
  bool _presenceBusy = false;

  @visibleForTesting
  SiteMapController get mapController => _mapController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final deepLinks = widget.deepLinks;
    if (deepLinks != null) {
      _deepLinkSub = deepLinks.stream.listen(
        (incidentId) => unawaited(_openIncidentDetailById(incidentId)),
      );
      final pending = deepLinks.takePending();
      if (pending != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_openIncidentDetailById(pending));
        });
      }
    }
    final database = widget.database;
    if (database == null) {
      _mapController = SiteMapController.forTesting(
        const MapSnapshot(
          layout: SiteLayout(
            id: 'empty',
            title: 'Peta',
            subtitle: '',
            bounds: PlanBounds(minX: -160, minY: -160, maxX: 160, maxY: 160),
          ),
        ),
      );
    } else {
      _mapRepository = SiteMapRepository(database);
      _mapController = SiteMapController(
        repository: _mapRepository!,
        readPatrolState: () => context.read<PatrolBloc>().state,
        readGuardUserId: _currentUserId,
        tileLoader: SatelliteTileLoader(),
        streetTileLoader: SatelliteTileLoader(
          cacheNamespace: 'osm',
          zoom: 16,
          maxTiles: 32,
          contextZoom: 13,
          contextMaxTiles: 24,
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          attribution: '© OpenStreetMap contributors',
        ),
      );
    }
  }

  String? _currentUserId() {
    final state = context.read<AuthBloc>().state;
    return state is Authenticated ? state.user.id : null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_loadPresence());
    }
  }

  Future<void> _loadPresence() async {
    final repository = context.read<PresenceRepository>();
    final online = await repository.refresh();
    if (!mounted) return;
    setState(() => _onDuty = online);
  }

  bool _hasActiveDuty() {
    final duty = context.read<DutyBloc>().state;
    return switch (duty) {
      DutyActive() => true,
      SchedulesLoaded(:final activeDutySession) => activeDutySession != null,
      _ => false,
    };
  }

  Future<void> _setOnDuty(bool online) async {
    if (!online && _hasActiveDuty()) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Matikan Siaga?'),
          content: const Text(
            'Masih ada tugas aktif. Patroli tidak bisa dimulai sampai Siaga lagi.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Tetap Tidak siaga'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    if (_presenceBusy) return;
    final repository = context.read<PresenceRepository>();
    final previous = _onDuty;
    setState(() {
      _presenceBusy = true;
      _onDuty = online;
    });
    try {
      final result = await repository.setOnDuty(online);
      if (!mounted) return;
      setState(() => _onDuty = result.online);
      if (result.error != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(result.error!)));
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _onDuty = previous);
    } finally {
      if (mounted) setState(() => _presenceBusy = false);
    }
  }

  /// Per-route progress and running state for the signed-in guard, memoised so
  /// a rebuild does not resubscribe the stream.
  Stream<Map<String, RouteRoundProgress>>? _completedRoundsStream(
    String? dutySessionId,
  ) {
    final userId = _currentUserId();
    if (userId == _roundsUserId && dutySessionId == _roundsDutyId) {
      return _roundsStream;
    }
    _roundsUserId = userId;
    _roundsDutyId = dutySessionId;
    final database = widget.database;
    _roundsStream = database == null || userId == null || dutySessionId == null
        ? Stream<Map<String, RouteRoundProgress>>.value(
            const <String, RouteRoundProgress>{},
          )
        : database.patrolSessionsDao
              .watchPatrolSessionsForDuty(dutySessionId)
              .map((sessions) {
                final progress = <String, RouteRoundProgress>{};
                for (final session in sessions) {
                  final key = RouteRoundProgress.key(
                    session.assignmentId,
                    session.routeId,
                  );
                  progress[key] = (progress[key] ?? const RouteRoundProgress())
                      .addSession(
                        completed: session.status == 'completed',
                        active: session.status == 'active',
                      );
                }
                return progress;
              });
    return _roundsStream;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final userId = _currentUserId();
    if (userId != null && userId != _bootstrappedUserId) {
      _bootstrappedUserId = userId;
      final dutyBloc = context.read<DutyBloc>();
      final patrolBloc = context.read<PatrolBloc>();
      dutyBloc.add(LoadSchedules(userId));
      dutyBloc.add(ActiveDutySessionSubscriptionRequested(userId));
      patrolBloc.add(ActivePatrolSessionLoaded(userId));
      patrolBloc.add(ActivePatrolSessionSubscriptionRequested(userId));
      unawaited(_mapController.refresh());
      unawaited(_mapController.startPositionUpdates());
      unawaited(_loadPresence());
    }

    _patrolSub ??= context.read<PatrolBloc>().stream.listen((_) {
      unawaited(_mapController.refresh());
    });
    _dutySub ??= context.read<DutyBloc>().stream.listen((_) {
      unawaited(_mapController.refresh());
    });

    // Master sync finishes after the first LoadSchedules on a cold start.
    // Without this, the UI keeps the empty state even though the directory and
    // assignments are already in SQLite.
    _syncSub ??= context.read<SyncBloc>().stream.listen((state) {
      if (state.status == SyncStatus.success &&
          _lastSyncStatus != SyncStatus.success) {
        final userId = _currentUserId();
        if (userId != null) {
          context.read<DutyBloc>().add(LoadSchedules(userId));
          unawaited(_mapController.refresh());
        }
      }
      _lastSyncStatus = state.status;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _patrolSub?.cancel();
    _dutySub?.cancel();
    _positionSub?.cancel();
    _syncSub?.cancel();
    _deepLinkSub?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  void _openLegacy(int index) {
    final screen = switch (index) {
      1 => const IncidentFeedScreen(),
      2 => const IncidentFeedScreen(initialFilter: IncidentFilter.urgent),
      3 => const ProfileScreen(),
      _ => const DutyHomeScreen(),
    };
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  void _openUrgentIncidents() {
    _push(const IncidentFeedScreen(initialFilter: IncidentFilter.urgent));
  }

  Future<void> _openPage(String title) async {
    if (title == 'Jadwal & Tugas') {
      await _openScheduleTasksPage();
      return;
    }
    if (title == 'Status Sinkronisasi') {
      _push(const SyncCenterScreen());
      return;
    }
    final database = widget.database;
    final repository = _mapRepository;
    if (database == null || repository == null) {
      _openComingSoon(title);
      return;
    }

    switch (title) {
      case 'Zona & Posko':
        final layout = await repository.layout();
        final buildings = await database.buildingsDao.getAllBuildings();
        final zones = await database.zonesDao.getAllZones();
        final checkpoints = await database.checkpointsDao
            .getActiveCheckpoints();
        final counts = <String, int>{};
        for (final checkpoint in checkpoints) {
          counts[checkpoint.zoneId] = (counts[checkpoint.zoneId] ?? 0) + 1;
        }
        final hubBuildings = [
          for (final building in buildings)
            SiteHubBuilding(
              name: building.name,
              zones: [
                for (final zone in zones.where(
                  (z) => z.buildingId == building.id,
                ))
                  SiteHubZone(
                    name: zone.name,
                    checkpointCount: counts[zone.id] ?? 0,
                  ),
              ],
            ),
        ];
        if (!mounted) return;
        _push(SiteHubScreen(layout: layout, buildings: hubBuildings));

      case 'Notifikasi':
        final store = ReadStateStore();
        final readIds = await store.readIds();
        if (!mounted) return;
        var incidents = context.read<IncidentBloc>().state.urgentIncidents;
        if (incidents.isEmpty) {
          try {
            incidents = await context.read<IncidentRepository>().getUrgentIncidents();
          } catch (_) {
            // keep bloc state fallback
          }
          if (!mounted) return;
        }
        final duty = context.read<DutyBloc>().state;
        final items = deriveNotifications(
          urgentIncidents: incidents,
          schedules: duty is SchedulesLoaded ? duty.schedules : const [],
          readIds: readIds,
          now: DateTime.now(),
        );
        _push(NotificationsScreen(items: items, store: store));

      case 'Rekap Kinerja':
        final userId = _currentUserId();
        if (userId == null) {
          _openComingSoon(title);
          return;
        }
        final sessions = await database.patrolSessionsDao
            .getPatrolSessionsForGuardSince(
              userId,
              DateTime.now().subtract(const Duration(days: 7)),
            );
        final eventsPerSession = <String, int>{};
        for (final session in sessions) {
          eventsPerSession[session.id] =
              (await database.patrolEventsDao.getPatrolEventsBySession(
                session.id,
              )).length;
        }
        if (!mounted) return;
        _push(
          RecapScreen(
            recap: buildRecap(
              sessions: sessions.map(_toEntitySession).toList(growable: false),
              eventsPerSession: eventsPerSession,
              now: DateTime.now(),
            ),
          ),
        );

      case 'Target & Pencapaian':
        final duty = context.read<DutyBloc>().state;
        final assignment = duty is SchedulesLoaded && duty.schedules.isNotEmpty
            ? duty.schedules.first
            : null;
        final patrol = context.read<PatrolBloc>().state;
        final active = patrol is PatrolActive ? patrol : null;
        final routeTargets = <TargetRouteProgress>[];
        var expected = 0;
        var completed = 0;
        if (assignment != null) {
          final today = await database.patrolSessionsDao
              .getPatrolSessionsForGuardSince(
                assignment.guardUserId,
                DateTime.now().subtract(const Duration(hours: 24)),
              );
          for (final route in assignment.effectiveRoutes) {
            final done = today
                .where(
                  (s) =>
                      s.assignmentId == assignment.assignmentId &&
                      s.routeId == route.routeId &&
                      s.status == 'completed',
                )
                .length;
            routeTargets.add(
              TargetRouteProgress(
                routeName: route.routeName,
                expectedRounds: route.expectedPatrolCount,
                completedRounds: done,
              ),
            );
            expected += route.expectedPatrolCount;
            completed += done;
          }
        }
        if (!mounted) return;
        _push(
          TargetsScreen(
            expectedRounds: expected,
            completedRounds: completed,
            routes: routeTargets,
            requiredCheckpoints: active == null
                ? 0
                : active.routeCheckpoints.where((rc) => rc.isRequired).length,
            doneCheckpoints: active?.completedEvents.length ?? 0,
            assignmentName: assignment?.shiftName,
          ),
        );

      default:
        _openComingSoon(title);
    }
  }

  /// Full schedule & task page behind the drawer entry. The home tab keeps
  /// showing today only; here every assignment and worked round is listed.
  Future<void> _openScheduleTasksPage() async {
    final database = widget.database;
    final userId = _currentUserId();
    if (database == null || userId == null) {
      _openComingSoon('Jadwal & Tugas');
      return;
    }

    final rows = await database.schedulesDao.getAssignmentsForGuard(userId);
    final sessions = await database.patrolSessionsDao
        .getPatrolSessionsForGuardSince(userId, DateTime.utc(2000));

    final eventsBySession = <String, List<PatrolEvent>>{};
    final roundsByRoute = <String, int>{};
    for (final session in sessions) {
      final events = await database.patrolEventsDao.getPatrolEventsBySession(
        session.id,
      );
      eventsBySession[session.id] = events;
      if (session.status == 'completed') {
        final key = RouteRoundProgress.key(
          session.assignmentId,
          session.routeId,
        );
        roundsByRoute[key] = (roundsByRoute[key] ?? 0) + 1;
      }
    }

    final routeNames = <String, String>{};
    for (final row in rows) {
      for (final route in row.routes) {
        routeNames[route.assignmentRoute.routeId] =
            route.assignmentRoute.routeName;
      }
    }

    final schedules = [
      for (final row in rows)
        ScheduleTaskEntry(
          assignmentId: row.assignment.id,
          routeName: row.routes.isEmpty
              ? (row.route?.name ?? row.assignment.routeId)
              : row.routes
                    .map((route) => route.assignmentRoute.routeName)
                    .join(', '),
          shiftName: row.shift?.name ?? row.schedule.shiftId,
          windowStartAt: row.assignment.windowStartAt,
          windowEndAt: row.assignment.windowEndAt,
          status: row.assignment.status,
          expectedRounds: row.routes.isEmpty
              ? row.assignment.expectedPatrolCount
              : row.routes.fold(
                  0,
                  (total, route) =>
                      total + route.assignmentRoute.expectedPatrolCount,
                ),
          completedRounds: row.routes.isEmpty
              ? (roundsByRoute[RouteRoundProgress.key(
                      row.assignment.id,
                      row.assignment.routeId,
                    )] ??
                    0)
              : row.routes.fold(
                  0,
                  (total, route) =>
                      total +
                      (roundsByRoute[RouteRoundProgress.key(
                            row.assignment.id,
                            route.assignmentRoute.routeId,
                          )] ??
                          0),
                ),
          routes: [
            for (final route in row.routes)
              ScheduleRouteTask(
                routeId: route.assignmentRoute.routeId,
                routeName: route.assignmentRoute.routeName,
                expectedRounds: route.assignmentRoute.expectedPatrolCount,
                completedRounds:
                    roundsByRoute[RouteRoundProgress.key(
                      row.assignment.id,
                      route.assignmentRoute.routeId,
                    )] ??
                    0,
              ),
          ],
        ),
    ];

    final rounds = [
      for (final session in sessions.reversed)
        RoundHistoryEntry(
          sessionId: session.id,
          routeName: routeNames[session.routeId] ?? 'Rute patroli',
          startedAt: session.startedAtDevice,
          completedAt: session.completedAtDevice,
          status: session.status,
          checkpointCount: eventsBySession[session.id]?.length ?? 0,
          photoCount:
              eventsBySession[session.id]
                  ?.where((event) => event.photoPath != null)
                  .length ??
              0,
        ),
    ];

    Future<List<RoundCheckpointEntry>> loadCheckpoints(String sessionId) async {
      final events = eventsBySession[sessionId] ?? const <PatrolEvent>[];
      final checkpoints = <String, Checkpoint?>{};
      final entries = <RoundCheckpointEntry>[];
      for (final event in events) {
        final checkpoint = checkpoints[event.checkpointId] ??= await database
            .checkpointsDao
            .getCheckpoint(event.checkpointId);
        entries.add(
          RoundCheckpointEntry(
            checkpointName: checkpoint?.name ?? event.checkpointId,
            checkpointCode: checkpoint?.code ?? '-',
            occurredAt: event.occurredAtDevice,
            photoPath: event.photoPath,
            selfiePath: event.selfiePath,
          ),
        );
      }
      return entries;
    }

    if (!mounted) return;
    _push(
      TaskHistoryScreen(
        schedules: schedules,
        rounds: rounds,
        loadRoundCheckpoints: loadCheckpoints,
      ),
    );
  }

  patrol_entity.PatrolSession _toEntitySession(PatrolSession row) =>
      patrol_entity.PatrolSession(
        id: row.id,
        dutySessionId: row.dutySessionId,
        guardUserId: row.guardUserId,
        assignmentId: row.assignmentId,
        routeId: row.routeId,
        routeVersionSnapshot: row.routeVersionSnapshot,
        runNumber: row.runNumber,
        sequenceModeSnapshot: row.sequenceModeSnapshot,
        status: row.status,
        startedAtServer: row.startedAtServer,
        completedAtServer: row.completedAtServer,
        startedAtDevice: row.startedAtDevice,
        completedAtDevice: row.completedAtDevice,
        syncedAt: row.syncedAt,
      );

  void _push(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  void _openComingSoon(String title) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => _ComingSoonScreen(title: title)),
    );
  }

  void _checkIn(DutyAssignment assignment) {
    final userId = _currentUserId();
    if (userId == null) return;
    final storage = context.read<SecureStorage>();
    storage.getServerDeviceId().then((deviceId) {
      if (!mounted) return;
      context.read<DutyBloc>().add(
        CheckInRequested(
          assignmentId: assignment.assignmentId,
          guardUserId: userId,
          deviceId: deviceId ?? '',
        ),
      );
    });
  }

  void _startRound(DutyAssignment assignment, AssignmentRoute route) {
    final duty = context.read<DutyBloc>().state;
    if (duty is! SchedulesLoaded || duty.activeDutySession == null) return;
    final active = duty.activeDutySession!;
    final userId = _currentUserId();
    if (userId == null) return;

    context.read<PatrolBloc>().add(
      StartPatrolRequested(
        dutySessionId: active.id,
        guardUserId: userId,
        assignmentId: active.assignmentId,
        routeId: route.routeId,
        routeVersion: route.routeVersion,
        sequenceMode: route.sequenceMode,
      ),
    );
  }

  void _completeRound() {
    final patrol = context.read<PatrolBloc>().state;
    if (patrol is! PatrolActive) return;
    context.read<PatrolBloc>().add(
      CompletePatrolRequested(patrol.patrolSession.id),
    );
  }

  void _checkOut() {
    final duty = context.read<DutyBloc>().state;
    if (duty is SchedulesLoaded && duty.activeDutySession != null) {
      context.read<DutyBloc>().add(
        CheckOutRequested(duty.activeDutySession!.id),
      );
    } else if (duty is DutyActive) {
      context.read<DutyBloc>().add(CheckOutRequested(duty.dutySession.id));
    }
  }

  Future<void> _openIncidentDetail(MapPlacement placement) {
    return _openIncidentDetailById(
      placement.id,
      onRetry: () => _openIncidentDetail(placement),
    );
  }

  Future<void> _openIncidentDetailById(
    String incidentId, {
    VoidCallback? onRetry,
  }) async {
    final repository = context.read<IncidentRepository>();
    try {
      final detail = await repository.getIncidentDetail(incidentId);
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: GlassColors.of(context).sheet,
        builder: (sheetContext) => IncidentDetailSheet(
          detail: detail,
          onClose: () => Navigator.of(sheetContext).maybePop(),
          onAcknowledge: () async {
            await repository.acknowledgeIncident(incidentId);
            if (!mounted) return;
            Navigator.of(sheetContext).maybePop();
            context.read<IncidentBloc>().add(const RefreshUrgentIncidents());
            ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('Insiden diakui.')));
          },
        ),
      );
    } catch (_) {
      if (!mounted) return;
      showIncidentDetailError(
        context,
        onRetry: onRetry ?? () => _openIncidentDetailById(incidentId),
      );
    }
  }

  void _onScan(MapPlacement placement) {
    final patrol = context.read<PatrolBloc>().state;
    if (patrol is! PatrolActive) return;
    for (final rc in patrol.routeCheckpoints) {
      if (rc.checkpointId == placement.id) {
        _onScanRoute(rc);
        return;
      }
    }
  }

  void _onScanRoute(patrol_entity.RouteCheckpoint routeCheckpoint) {
    final patrol = context.read<PatrolBloc>().state;
    if (patrol is! PatrolActive) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QrScannerScreen(
          session: patrol.patrolSession,
          routeCheckpoint: routeCheckpoint,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final dutyState = context.watch<DutyBloc>().state;
    final syncState = context.watch<SyncBloc>().state;
    final activeDutyId = switch (dutyState) {
      DutyActive(:final dutySession) => dutySession.id,
      SchedulesLoaded(:final activeDutySession) => activeDutySession?.id,
      _ => null,
    };

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: glass.canvas,
      drawer: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, authState) {
          final user = authState is Authenticated ? authState.user : null;
          return MainDrawer(
            name: user?.name ?? 'Security',
            role: user?.role ?? 'guard',
            onClose: () => _scaffoldKey.currentState?.closeDrawer(),
            onOpenLegacy: _openLegacy,
            onOpenPage: _openPage,
            onDuty: _onDuty,
            onToggleOnDuty: _presenceBusy
                ? null
                : () => unawaited(_setOnDuty(!_onDuty)),
          );
        },
      ),
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Positioned(
              top: -90,
              left: -70,
              child: _AmbientOrb(
                color: glass.textPrimary.withValues(alpha: 0.045),
              ),
            ),
            Positioned(
              bottom: 100,
              right: -90,
              child: _AmbientOrb(
                color: glass.textSecondary.withValues(alpha: 0.035),
              ),
            ),
            Column(
              children: [
                _buildHeader(activeDutyId),
                ShellTopTabs(
                  selectedIndex: _selectedIndex,
                  onSelected: (index) => setState(() {
                    _selectedIndex = index;
                    if (index == 1) _tasksBuilt = true;
                  }),
                ),
                const SyncBanner(),
                Expanded(
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: [
                      MapTab(
                        controller: _mapController,
                        onScan: _onScan,
                        onOpenIncident: _openIncidentDetail,
                        onOpenCheckpointDetail: (_) =>
                            _openComingSoon('Detail checkpoint'),
                        onReportIncident: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const IncidentReportScreen(),
                          ),
                        ),
                      ),
                      _tasksBuilt
                          ? TasksTab(
                              onScan: (rc) => _onScanRoute(rc),
                              onCheckIn: _checkIn,
                              onStartRound: _startRound,
                              onCompleteRound: _completeRound,
                              onCheckOut: _checkOut,
                              onDuty: _onDuty,
                              onSetOnDuty: (online) =>
                                  unawaited(_setOnDuty(online)),
                              routeProgress: _completedRoundsStream(
                                activeDutyId,
                              ),
                              online:
                                  syncState.effectiveConnection ==
                                  SyncConnection.connected,
                            )
                          : const SizedBox.shrink(),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(String? activeDutyId) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        final user = authState is Authenticated ? authState.user : null;
        return BlocBuilder<PatrolBloc, PatrolState>(
          builder: (context, patrolState) {
            return BlocBuilder<IncidentBloc, IncidentState>(
              builder: (context, incidentState) {
                final active = patrolState is PatrolActive ? patrolState : null;
                final required = active == null
                    ? 0
                    : active.routeCheckpoints
                          .where((rc) => rc.isRequired)
                          .length;
                final done = active == null
                    ? 0
                    : active.completedEvents
                          .where(
                            (event) => active.routeCheckpoints.any(
                              (rc) =>
                                  rc.isRequired &&
                                  rc.checkpointId == event.checkpointId,
                            ),
                          )
                          .length;

                return BlocBuilder<SyncBloc, SyncState>(
                  builder: (context, syncState) {
                    final indicator =
                        syncState.effectiveDataState ==
                            SyncDataState.needsReview
                        ? SyncIndicator.pending
                        : switch (syncState.status) {
                            SyncStatus.inProgress => SyncIndicator.syncing,
                            SyncStatus.error => SyncIndicator.failed,
                            SyncStatus.offline => SyncIndicator.offline,
                            SyncStatus.needsReview => SyncIndicator.pending,
                            _ =>
                              syncState.pendingCount > 0
                                  ? SyncIndicator.pending
                                  : SyncIndicator.synced,
                          };
                    return IdentityHeader(
                      name: user?.name ?? 'Security',
                      role: user?.role ?? 'guard',
                      userId: user?.id,
                      presenceOnline: _onDuty,
                      dutyStatusLabel: activeDutyId != null && active == null
                          ? 'Sedang bertugas'
                          : null,
                      patrolStatusLabel: active != null
                          ? 'Sedang patroli'
                          : null,
                      checkpointLabel: active == null
                          ? null
                          : '$done/$required',
                      urgentCount: incidentState.urgentIncidents.length,
                      onUrgentTap: _openUrgentIncidents,
                      syncIndicator: indicator,
                      onOpenDrawer: () =>
                          _scaffoldKey.currentState?.openDrawer(),
                      onSyncTap: () => _push(const SyncCenterScreen()),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

class _ComingSoonScreen extends StatelessWidget {
  const _ComingSoonScreen({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    return Scaffold(
      backgroundColor: glass.canvas,
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text(
          'Halaman ini belum tersedia.',
          style: TextStyle(color: glass.textMuted),
        ),
      ),
    );
  }
}

/// Cheap ambient depth: a radial gradient, no blur layer.
class _AmbientOrb extends StatelessWidget {
  final Color color;

  const _AmbientOrb({required this.color});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: 280,
        height: 280,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      ),
    );
  }
}
