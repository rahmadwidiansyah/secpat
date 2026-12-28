import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:secpat_mobile/core/background/sync_worker.dart';
import 'package:secpat_mobile/core/crypto/qr_key_material.dart';
import 'package:secpat_mobile/core/notifications/fcm_route.dart';
import 'package:secpat_mobile/core/notifications/fcm_service.dart';
import 'package:secpat_mobile/core/notifications/incident_deep_links.dart';
import 'package:secpat_mobile/core/notifications/urgent_alarm.dart';
import 'package:secpat_mobile/core/notifications/urgent_alert.dart';
import 'package:secpat_mobile/core/notifications/urgent_push_bridge.dart';
import 'package:secpat_mobile/features/incident/presentation/screens/incident_feed_screen.dart';
import 'package:secpat_mobile/core/database/app_database.dart' hide SyncState;
import 'package:secpat_mobile/core/network/api_client.dart';
import 'package:secpat_mobile/core/security/secure_storage.dart';
import 'package:secpat_mobile/core/sync/connectivity_sync_binder.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/core/theme/theme_mode_scope.dart';
import 'package:secpat_mobile/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:secpat_mobile/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:secpat_mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:secpat_mobile/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:secpat_mobile/features/auth/domain/usecases/get_offline_ticket_usecase.dart';
import 'package:secpat_mobile/features/auth/domain/usecases/login_usecase.dart';
import 'package:secpat_mobile/features/auth/domain/usecases/logout_usecase.dart';
import 'package:secpat_mobile/features/auth/domain/usecases/refresh_token_usecase.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:secpat_mobile/features/auth/presentation/screens/login_screen.dart';
import 'package:secpat_mobile/features/duty/data/datasources/duty_local_datasource.dart';
import 'package:secpat_mobile/features/duty/data/datasources/duty_remote_datasource.dart';
import 'package:secpat_mobile/features/duty/data/repositories/duty_repository_impl.dart';
import 'package:secpat_mobile/features/duty/domain/usecases/check_in_usecase.dart';
import 'package:secpat_mobile/features/duty/domain/usecases/check_out_usecase.dart';
import 'package:secpat_mobile/features/duty/domain/usecases/get_active_duty_session_usecase.dart';
import 'package:secpat_mobile/features/duty/domain/usecases/get_today_schedules_usecase.dart';
import 'package:secpat_mobile/features/duty/domain/usecases/watch_active_duty_session_usecase.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_bloc.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_state.dart';
import 'package:secpat_mobile/features/face_verification/data/repositories/face_verification_repository_impl.dart';
import 'package:secpat_mobile/features/face_verification/domain/usecases/record_face_verification_usecase.dart';
import 'package:secpat_mobile/features/master_sync/data/datasources/master_sync_remote_datasource.dart';
import 'package:secpat_mobile/features/master_sync/data/repositories/master_sync_repository_impl.dart';
import 'package:secpat_mobile/features/master_sync/domain/usecases/sync_master_data_usecase.dart';
import 'package:secpat_mobile/features/patrol/data/datasources/patrol_local_datasource.dart';
import 'package:secpat_mobile/features/patrol/data/datasources/patrol_remote_datasource.dart';
import 'package:secpat_mobile/features/patrol/data/repositories/patrol_repository_impl.dart';
import 'package:secpat_mobile/features/presence/data/presence_repository.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/complete_patrol_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/get_active_patrol_session_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/get_patrol_events_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/get_patrol_findings_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/get_route_checkpoints_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/record_checklist_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/record_finding_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/record_patrol_event_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/scan_checkpoint_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/start_patrol_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/take_checkpoint_photo_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/take_selfie_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/watch_active_patrol_session_usecase.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_bloc.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_state.dart';
import 'package:secpat_mobile/features/shell/presentation/screens/main_shell.dart';
import 'package:secpat_mobile/features/sync/data/datasources/sync_remote_datasource.dart';
import 'package:secpat_mobile/core/sync/local_sequence_generator.dart';
import 'package:secpat_mobile/features/sync/data/repositories/media_upload_coordinator.dart';
import 'package:secpat_mobile/features/sync/data/repositories/sync_pull_coordinator.dart';
import 'package:secpat_mobile/features/sync/data/repositories/sync_pull_processor.dart';
import 'package:secpat_mobile/features/sync/data/repositories/sync_repository_impl.dart';
import 'package:secpat_mobile/features/sync/domain/usecases/sync_pull_usecase.dart';
import 'package:secpat_mobile/features/sync/domain/usecases/sync_push_usecase.dart';
import 'package:secpat_mobile/features/sync/domain/sync_urgency.dart';
import 'package:secpat_mobile/features/sync/presentation/bloc/sync_bloc.dart';
import 'package:secpat_mobile/features/incident/data/datasources/incident_local_datasource.dart';
import 'package:secpat_mobile/features/incident/data/datasources/incident_remote_datasource.dart';
import 'package:secpat_mobile/features/incident/data/repositories/incident_repository_impl.dart';
import 'package:secpat_mobile/features/incident/data/repositories/sos_repository.dart';
import 'package:secpat_mobile/features/incident/domain/repositories/incident_repository.dart';
import 'package:secpat_mobile/features/incident/domain/usecases/acknowledge_incident_usecase.dart';
import 'package:secpat_mobile/features/incident/domain/usecases/get_urgent_incidents_usecase.dart';
import 'package:secpat_mobile/features/incident/domain/usecases/pull_urgent_incidents_usecase.dart';
import 'package:secpat_mobile/features/incident/presentation/bloc/incident_bloc.dart';
import 'package:secpat_mobile/features/update/data/apk_verifier.dart';
import 'package:secpat_mobile/features/update/data/update_api_service.dart';
import 'package:secpat_mobile/features/update/data/update_download_service.dart';
import 'package:secpat_mobile/features/update/data/update_platform.dart';
import 'package:secpat_mobile/features/update/data/update_preferences.dart';
import 'package:secpat_mobile/features/update/data/update_service.dart';
import 'package:secpat_mobile/features/update/domain/update_check_result.dart';
import 'package:secpat_mobile/features/update/presentation/update_dialog.dart';

class SecPatApp extends StatefulWidget {
  const SecPatApp({
    super.key,
    required this.database,
    required this.secureStorage,
    this.autoSync = true,
    this.startupNotice,
  });

  final AppDatabase database;
  final SecureStorage secureStorage;
  final bool autoSync;
  final String? startupNotice;

  @override
  State<SecPatApp> createState() => _SecPatAppState();
}

class _SecPatAppState extends State<SecPatApp> {
  late final AuthBloc _authBloc;
  late final DutyBloc _dutyBloc;
  late final PatrolBloc _patrolBloc;
  late final SyncBloc _syncBloc;
  late final IncidentBloc _incidentBloc;
  late final IncidentRepository _incidentRepository;
  late final PresenceRepository _presenceRepository;
  late final SosRepository _sosRepository;
  late final RecordFaceVerificationUseCase _recordFaceVerificationUseCase;
  late final SyncMasterDataUseCase _syncMasterDataUseCase;
  late final UpdateService _updateService;
  AppLifecycleListener? _lifecycle;
  ThemeMode _themeMode = ThemeMode.system;
  StreamSubscription<AuthState>? _authSyncSubscription;
  StreamSubscription<DutyState>? _dutySyncSubscription;
  StreamSubscription<PatrolState>? _patrolSyncSubscription;
  StreamSubscription<IncidentState>? _incidentSyncSubscription;
  PatrolState? _lastPatrolState;
  FcmService? _fcmService;
  final UrgentAlarm _urgentAlarm = UrgentAlarm();
  final IncidentDeepLinks _incidentDeepLinks = IncidentDeepLinks();
  final UrgentPushBridge _urgentPushBridge = UrgentPushBridge();
  late final UrgentAlert _urgentAlert = UrgentAlert(
    navigatorKey: _navigatorKey,
    startSound: () => _urgentAlarm.start(),
    stopSound: () => _urgentAlarm.stop(),
    openIncident: (id) {
      if (id.isNotEmpty) {
        _incidentDeepLinks.open(id);
      } else {
        final context = _navigatorKey.currentContext;
        if (context != null) {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const IncidentFeedScreen(
                initialFilter: IncidentFilter.urgent,
              ),
            ),
          );
        }
      }
    },
  );
  ConnectivitySyncBinder? _connectivitySyncBinder;
  Timer? _syncDebounce;
  Timer? _foregroundSyncTimer;
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();

    final startupNotice = widget.startupNotice;
    if (startupNotice != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final navigatorContext = _navigatorKey.currentContext;
        if (navigatorContext == null) return;
        showDialog<void>(
          context: navigatorContext,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Database lokal diatur ulang'),
            content: Text(startupNotice),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Mengerti'),
              ),
            ],
          ),
        );
      });
    }

    final database = widget.database;
    final apiClient = ApiClient(secureStorage: widget.secureStorage);
    final updatePlatform = MethodChannelUpdatePlatform();
    _updateService = UpdateService(
      api: UpdateApiService(apiClient: apiClient),
      preferences: SharedPreferencesUpdatePreferences(),
      downloader: UpdateDownloadService(),
      verifier: ApkVerifier(platform: updatePlatform),
      platform: updatePlatform,
    );
    final presenceRepository = PresenceRepository(
      apiClient: apiClient,
      database: database,
    );
    _presenceRepository = presenceRepository;
    _sosRepository = SosRepository(apiClient: apiClient);

    final authRepository = AuthRepositoryImpl(
      AuthLocalDataSourceImpl(widget.secureStorage),
      AuthRemoteDataSourceImpl(apiClient),
    );
    _authBloc = AuthBloc(
      loginUseCase: LoginUseCase(authRepository),
      logoutUseCase: LogoutUseCase(authRepository),
      getOfflineTicketUseCase: GetOfflineTicketUseCase(authRepository),
      getCurrentUserUseCase: GetCurrentUserUseCase(authRepository),
      refreshTokenUseCase: RefreshTokenUseCase(authRepository),
    );
    // Offline-first session restore on app start: reuse a still-valid cached
    // offline ticket and cached user profile when no network is available.
    _authBloc.add(const OfflineTicketLoaded());

    final sequenceGenerator = LocalSequenceGenerator(database.syncStateDao);
    final patrolLocalDataSource = PatrolLocalDataSourceImpl(
      database.patrolSessionsDao,
      database.patrolEventsDao,
      database.checkpointsDao,
      database.routesDao,
      database.routeCheckpointsDao,
      patrolFindingsDao: database.patrolFindingsDao,
    );
    final dutyRepository = DutyRepositoryImpl(
      DutyLocalDataSourceImpl(database.dutySessionsDao, database.schedulesDao),
      DutyRemoteDataSourceImpl(apiClient),
      database.outboxDao,
      sequenceGenerator,
      patrolLocalDataSource,
      isOnline: () async {
        final results = await Connectivity().checkConnectivity();
        return !results.contains(ConnectivityResult.none);
      },
    );
    _dutyBloc = DutyBloc(
      checkInUseCase: CheckInUseCase(dutyRepository),
      checkOutUseCase: CheckOutUseCase(dutyRepository),
      getActiveDutySessionUseCase: GetActiveDutySessionUseCase(dutyRepository),
      watchActiveDutySessionUseCase: WatchActiveDutySessionUseCase(
        dutyRepository,
      ),
      getTodaySchedulesUseCase: GetTodaySchedulesUseCase(dutyRepository),
    );

    final patrolRepository = PatrolRepositoryImpl(
      patrolLocalDataSource,
      PatrolRemoteDataSourceImpl(apiClient),
      database.outboxDao,
      sequenceGenerator,
      mediaAssetsDao: database.mediaAssetsDao,
      outboxUploadsDao: database.outboxUploadsDao,
      syncStateDao: database.syncStateDao,
      dutyServerConfirmed: (dutySessionId) async {
        final raw = await database.syncStateDao.getSyncState('duty_id_map');
        if (raw == null) return false;
        try {
          final decoded = jsonDecode(raw);
          return decoded is Map && decoded.containsKey(dutySessionId);
        } catch (_) {
          return false;
        }
      },
    );
    _patrolBloc = PatrolBloc(
      startPatrolUseCase: StartPatrolUseCase(patrolRepository),
      completePatrolUseCase: CompletePatrolUseCase(patrolRepository),
      recordPatrolEventUseCase: RecordPatrolEventUseCase(patrolRepository),
      recordChecklistUseCase: RecordChecklistUseCase(patrolRepository),
      recordFindingUseCase: RecordFindingUseCase(patrolRepository),
      getPatrolFindingsUseCase: GetPatrolFindingsUseCase(patrolRepository),
      getActivePatrolSessionUseCase: GetActivePatrolSessionUseCase(
        patrolRepository,
      ),
      watchActivePatrolSessionUseCase: WatchActivePatrolSessionUseCase(
        patrolRepository,
      ),
      getRouteCheckpointsUseCase: GetRouteCheckpointsUseCase(patrolRepository),
      getPatrolEventsUseCase: GetPatrolEventsUseCase(patrolRepository),
      scanCheckpointUseCase: ScanCheckpointUseCase(
        patrolRepository,
        // v2 QR names its signing key; resolve the cached public key by id.
        publicKeyLookup: (keyId) async {
          final key = await database.qrSigningKeysDao.getKey(keyId);
          return rawPublicKeyBase64(key?.publicKeyRaw);
        },
      ),
      takePhotoUseCase: TakeCheckpointPhotoUseCase(),
      takeSelfieUseCase: TakeSelfieUseCase(),
    );

    final incidentRemoteDataSource = IncidentRemoteDataSourceImpl(apiClient);
    final incidentRepository = IncidentRepositoryImpl(
      IncidentLocalDataSourceImpl(
        database.incidentsDao,
        database.incidentPrioritiesDao,
      ),
      database.outboxDao,
      database.mediaAssetsDao,
      LocalSequenceGenerator(database.syncStateDao),
      outboxUploadsDao: database.outboxUploadsDao,
      remoteDataSource: incidentRemoteDataSource,
    );
    _incidentRepository = incidentRepository;
    final pullUrgentIncidentsUseCase = PullUrgentIncidentsUseCase(
      incidentRepository,
      incidentRemoteDataSource,
    );
    _incidentBloc = IncidentBloc(
      pullUrgentIncidentsUseCase: pullUrgentIncidentsUseCase,
      acknowledgeIncidentUseCase: AcknowledgeIncidentUseCase(
        incidentRepository,
      ),
      getUrgentIncidentsUseCase: GetUrgentIncidentsUseCase(incidentRepository),
    );

    _recordFaceVerificationUseCase = RecordFaceVerificationUseCase(
      FaceVerificationRepositoryImpl(database.outboxDao, sequenceGenerator),
      onRecorded: _requestSyncNow,
    );

    final syncRemoteDataSource = SyncRemoteDataSourceImpl(apiClient);
    final syncPullProcessor = SyncPullProcessor(database);
    _syncMasterDataUseCase = SyncMasterDataUseCase(
      MasterSyncRepositoryImpl(
        MasterSyncRemoteDataSourceImpl(apiClient),
        database,
        syncPullProcessor,
      ),
    );
    final mediaUploadCoordinator = MediaUploadCoordinator(
      db: database,
      remoteDataSource: syncRemoteDataSource,
    );
    final syncRepository = SyncRepositoryImpl(
      outboxDao: database.outboxDao,
      syncStateDao: database.syncStateDao,
      remoteDataSource: syncRemoteDataSource,
      deviceIdProvider: widget.secureStorage.getServerDeviceId,
      pullCoordinator: SyncPullCoordinator(
        remoteDataSource: syncRemoteDataSource,
        syncStateDao: database.syncStateDao,
        processor: syncPullProcessor,
      ),
      mediaUploadCoordinator: mediaUploadCoordinator,
      urgentIncidentPuller: () => pullUrgentIncidentsUseCase(),
      incidentPuller: () async {
        await incidentRepository.getIncidentHistory();
      },
      incidentsDao: database.incidentsDao,
      patrolFindingsDao: database.patrolFindingsDao,
      dutySessionsDao: database.dutySessionsDao,
      assignmentsDao: database.assignmentsDao,
      presenceHeartbeat: presenceRepository.heartbeat,
    );
    _syncBloc = SyncBloc(
      syncPushUseCase: SyncPushUseCase(syncRepository),
      syncPullUseCase: SyncPullUseCase(syncRepository),
      getPendingCount: syncRepository.getPendingCount,
      getRejectedCount: syncRepository.getRejectedCount,
      syncMasterData: _syncMasterDataUseCase.call,
      resetRetryBackoff: syncRepository.clearRetrySchedule,
    );

    _authSyncSubscription = _authBloc.stream.listen((state) {
      if (state is Authenticated) {
        _requestMasterSync();
        _startForegroundSync();
        unawaited(registerSyncWorkManager());
        // Token yang gagal diunggah sebelum login dicoba ulang setelah sesi
        // aktif sehingga HP ini tetap terdaftar untuk push insiden.
        unawaited(_fcmService?.retryUpload());
      } else if (state is Unauthenticated) {
        _syncDebounce?.cancel();
        _foregroundSyncTimer?.cancel();
        _foregroundSyncTimer = null;
        unawaited(cancelSyncWorkManager());
      }
    });
    // Every local duty/patrol write that emits a state change asks sync to
    // coalesce a follow-up run. SyncBloc + repository single-flight prevent a
    // retry storm; retryable events are picked up by backoff/periodic sync.
    _dutySyncSubscription = _dutyBloc.stream.listen(
      (state) => _requestSync(urgencyForDutyState(state)),
    );
    _patrolSyncSubscription = _patrolBloc.stream.listen((state) {
      final previous = _lastPatrolState;
      _lastPatrolState = state;
      _requestSync(urgencyForPatrolState(state, previous: previous));
    });
    _incidentSyncSubscription = _incidentBloc.stream.listen(
      (_) => _requestSync(SyncUrgency.immediate),
    );

    _connectivitySyncBinder = ConnectivitySyncBinder(
      connectedStream: Connectivity().onConnectivityChanged.map(
        (results) => results.any((result) => result != ConnectivityResult.none),
      ),
      requestSync: _requestSyncNow,
      onConnectionChanged: (connected) =>
          _syncBloc.add(SyncConnectivityChanged(connected)),
    );
    unawaited(_connectivitySyncBinder!.start());

    // onPause fires before onDetach on Android; registering in both would call
    // the WorkManager platform channel twice for the same transition.
    _lifecycle = AppLifecycleListener(
      onResume: _requestSyncNow,
      onPause: () => unawaited(_scheduleBackgroundSync()),
    );

    // Push insiden urgent memicu pull inbox; token perangkat diunggah ke
    // server agar broadcast bisa dikirim ke HP ini.
    _fcmService = FcmService(
      onRoute: (route, data) {
        final incidentId = (data['incident_id'] ?? '').toString().trim();
        if (route == FcmRoute.openIncident) {
          _urgentAlert.dismiss();
          if (incidentId.isNotEmpty) _incidentDeepLinks.open(incidentId);
        } else if (route == FcmRoute.pullUrgent) {
          _urgentAlert.show(incidentId);
        }
        _incidentBloc.add(const RefreshUrgentIncidents());
      },
      uploadToken: (token) async {
        final deviceUuid = await apiClient.getOrCreateDeviceUuid();
        await apiClient.post(
          '/api/v1/devices/fcm-token',
          data: {
            'device_uuid': deviceUuid,
            'fcm_token': token,
            'supports_native_urgent_push': true,
          },
        );
      },
    );
    unawaited(_fcmService!.init());
    unawaited(
      _urgentPushBridge.start(
        onOpenIncident: (incidentId) {
          _urgentAlert.dismiss();
          _incidentDeepLinks.open(incidentId);
          _incidentBloc.add(const RefreshUrgentIncidents());
        },
      ),
    );

    // Update check berjalan setelah frame pertama dan tidak pernah memblokir
    // startup; kegagalan native/jaringan diabaikan (offline-first).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_checkForUpdateOnStartup());
    });
  }

  Future<void> _checkForUpdateOnStartup() async {
    try {
      final version = await _updateService.currentVersion();
      final result = await _updateService.checkForUpdate(
        currentVersionCode: version.versionCode,
      );
      if (!mounted || result is! UpdateAvailable) return;
      final navigatorContext = _navigatorKey.currentContext;
      if (navigatorContext == null || !navigatorContext.mounted) return;
      await showUpdateAvailableDialog(
        context: navigatorContext,
        gateway: _updateService,
        info: result.info,
        currentVersionCode: version.versionCode,
      );
    } catch (_) {
      // Aplikasi tetap bisa dipakai offline bila pengecekan gagal.
    }
  }

  void _requestMasterSync() {
    if (!widget.autoSync) return;
    if (_authBloc.state is! Authenticated) return;
    _syncBloc.add(const MasterSyncRequested());
  }

  void _requestSync([SyncUrgency urgency = SyncUrgency.debounced]) {
    if (!widget.autoSync) return;
    if (_authBloc.state is! Authenticated) return;

    if (urgency == SyncUrgency.immediate) {
      // Drop a queued debounce so it cannot fire a redundant sync afterwards.
      _syncDebounce?.cancel();
      _requestSyncNow();
      return;
    }

    // Bloc emissions arrive in bursts (session + events + checklist); coalesce
    // them into one sync instead of one run per emission.
    _syncDebounce?.cancel();
    _syncDebounce = Timer(syncBatchDebounce, _requestSyncNow);
  }

  /// Immediate sync for connectivity changes and app resume.
  void _requestSyncNow() {
    if (!widget.autoSync) return;
    if (_authBloc.state is! Authenticated) return;
    _syncDebounce?.cancel();
    _syncBloc.add(const SyncRequested());
  }

  /// Keeps foreground data fresh: pull every 60 s while the app is resumed and
  /// the guard is logged in. Background sync is handled by WorkManager.
  void _startForegroundSync() {
    _foregroundSyncTimer?.cancel();
    _foregroundSyncTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (_authBloc.state is! Authenticated) return;
      if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      _syncBloc.add(const SyncRequested());
    });
  }

  /// Schedules one background sync when the app leaves the foreground with
  /// unsent work. Reads SQLite directly because the bloc count can be stale.
  Future<void> _scheduleBackgroundSync() async {
    _syncDebounce?.cancel();
    if (_authBloc.state is! Authenticated) return;

    try {
      if (!await hasPendingWork(widget.database)) return;
      // Auth may have changed during the await.
      if (_authBloc.state is! Authenticated) return;
      await registerOneTimeSync();
    } catch (_) {
      // Background scheduling is best-effort; the periodic worker remains.
    }
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    _syncDebounce?.cancel();
    _foregroundSyncTimer?.cancel();
    _authSyncSubscription?.cancel();
    _dutySyncSubscription?.cancel();
    _patrolSyncSubscription?.cancel();
    _incidentSyncSubscription?.cancel();
    _urgentAlert.dismiss();
    _urgentPushBridge.dispose();
    unawaited(_fcmService?.dispose());
    unawaited(_incidentDeepLinks.dispose());
    _connectivitySyncBinder?.stop();
    _authBloc.close();
    _dutyBloc.close();
    _patrolBloc.close();
    _syncBloc.close();
    _incidentBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<SecureStorage>.value(
      value: widget.secureStorage,
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: _authBloc),
          BlocProvider<DutyBloc>.value(value: _dutyBloc),
          BlocProvider<PatrolBloc>.value(value: _patrolBloc),
          BlocProvider<SyncBloc>.value(value: _syncBloc),
          BlocProvider<IncidentBloc>.value(value: _incidentBloc),
          RepositoryProvider<IncidentRepository>.value(
            value: _incidentRepository,
          ),
          RepositoryProvider<PresenceRepository>.value(
            value: _presenceRepository,
          ),
          RepositoryProvider<SosRepository>.value(value: _sosRepository),
          RepositoryProvider<AppDatabase>.value(value: widget.database),
          RepositoryProvider<UpdateGateway>.value(value: _updateService),
          RepositoryProvider<RecordFaceVerificationUseCase>.value(
            value: _recordFaceVerificationUseCase,
          ),
        ],
        child: ThemeModeScope(
          themeMode: _themeMode,
          onChanged: (mode) => setState(() => _themeMode = mode),
          child: MaterialApp(
            title: 'TVRI Security',
            debugShowCheckedModeBanner: false,
            navigatorKey: _navigatorKey,
            theme: buildAppTheme(Brightness.light),
            darkTheme: buildAppTheme(Brightness.dark),
            themeMode: _themeMode,
            home: AuthGate(
              authenticatedBuilder: (_) => MainShell(
                database: widget.database,
                deepLinks: _incidentDeepLinks,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key, this.authenticatedBuilder});

  final WidgetBuilder? authenticatedBuilder;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state is AuthChecking) {
          return const _AuthSplash();
        }
        if (state is Authenticated) {
          return authenticatedBuilder?.call(context) ??
              MainShell(database: context.read<AppDatabase>());
        }
        return const LoginScreen();
      },
    );
  }
}

class _AuthSplash extends StatelessWidget {
  const _AuthSplash();

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    return Scaffold(
      backgroundColor: glass.canvas,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/icons/tvri_logo.png', width: 120),
            const SizedBox(height: 20),
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: glass.accentText,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Memeriksa sesi...',
              style: TextStyle(color: glass.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
