import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:secpat_mobile/core/background/sync_worker.dart';
import 'package:secpat_mobile/core/notifications/fcm_placeholder.dart';
import 'package:secpat_mobile/core/database/app_database.dart' hide SyncState;
import 'package:secpat_mobile/core/network/api_client.dart';
import 'package:secpat_mobile/core/security/secure_storage.dart';
import 'package:secpat_mobile/core/sync/connectivity_sync_binder.dart';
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
import 'package:secpat_mobile/features/patrol/domain/usecases/complete_patrol_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/get_active_patrol_session_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/get_patrol_events_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/get_route_checkpoints_usecase.dart';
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
import 'package:secpat_mobile/features/sync/domain/usecases/sync_all_usecase.dart';
import 'package:secpat_mobile/features/sync/presentation/bloc/sync_bloc.dart';
import 'package:secpat_mobile/features/incident/data/datasources/incident_local_datasource.dart';
import 'package:secpat_mobile/features/incident/data/datasources/incident_remote_datasource.dart';
import 'package:secpat_mobile/features/incident/data/repositories/incident_repository_impl.dart';
import 'package:secpat_mobile/features/incident/domain/repositories/incident_repository.dart';
import 'package:secpat_mobile/features/incident/domain/usecases/acknowledge_incident_usecase.dart';
import 'package:secpat_mobile/features/incident/domain/usecases/get_urgent_incidents_usecase.dart';
import 'package:secpat_mobile/features/incident/domain/usecases/pull_urgent_incidents_usecase.dart';
import 'package:secpat_mobile/features/incident/presentation/bloc/incident_bloc.dart';

class SecPatApp extends StatefulWidget {
  const SecPatApp({
    super.key,
    required this.database,
    required this.secureStorage,
    this.autoSync = true,
  });

  final AppDatabase database;
  final SecureStorage secureStorage;
  final bool autoSync;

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
  late final RecordFaceVerificationUseCase _recordFaceVerificationUseCase;
  late final SyncMasterDataUseCase _syncMasterDataUseCase;
  AppLifecycleListener? _lifecycle;
  StreamSubscription<AuthState>? _authSyncSubscription;
  StreamSubscription<DutyState>? _dutySyncSubscription;
  StreamSubscription<PatrolState>? _patrolSyncSubscription;
  StreamSubscription<Map<String, dynamic>>? _fcmSubscription;
  ConnectivitySyncBinder? _connectivitySyncBinder;

  @override
  void initState() {
    super.initState();

    final database = widget.database;
    final apiClient = ApiClient(secureStorage: widget.secureStorage);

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
    );
    final dutyRepository = DutyRepositoryImpl(
      DutyLocalDataSourceImpl(
        database.dutySessionsDao,
        database.schedulesDao,
      ),
      DutyRemoteDataSourceImpl(apiClient),
      database.outboxDao,
      sequenceGenerator,
      patrolLocalDataSource,
    );
    _dutyBloc = DutyBloc(
      checkInUseCase: CheckInUseCase(dutyRepository),
      checkOutUseCase: CheckOutUseCase(dutyRepository),
      getActiveDutySessionUseCase: GetActiveDutySessionUseCase(dutyRepository),
      watchActiveDutySessionUseCase:
          WatchActiveDutySessionUseCase(dutyRepository),
      getTodaySchedulesUseCase: GetTodaySchedulesUseCase(dutyRepository),
    );

    final patrolRepository = PatrolRepositoryImpl(
      patrolLocalDataSource,
      PatrolRemoteDataSourceImpl(apiClient),
      database.outboxDao,
      sequenceGenerator,
      mediaAssetsDao: database.mediaAssetsDao,
      outboxUploadsDao: database.outboxUploadsDao,
    );
    _patrolBloc = PatrolBloc(
      startPatrolUseCase: StartPatrolUseCase(patrolRepository),
      completePatrolUseCase: CompletePatrolUseCase(patrolRepository),
      recordPatrolEventUseCase: RecordPatrolEventUseCase(patrolRepository),
      getActivePatrolSessionUseCase:
          GetActivePatrolSessionUseCase(patrolRepository),
      watchActivePatrolSessionUseCase:
          WatchActivePatrolSessionUseCase(patrolRepository),
      getRouteCheckpointsUseCase:
          GetRouteCheckpointsUseCase(patrolRepository),
      getPatrolEventsUseCase: GetPatrolEventsUseCase(patrolRepository),
      scanCheckpointUseCase: ScanCheckpointUseCase(patrolRepository),
      takePhotoUseCase: TakeCheckpointPhotoUseCase(),
      takeSelfieUseCase: TakeSelfieUseCase(),
    );

    final incidentRepository = IncidentRepositoryImpl(
      IncidentLocalDataSourceImpl(
        database.incidentsDao,
        database.incidentPrioritiesDao,
      ),
      database.outboxDao,
      database.mediaAssetsDao,
      LocalSequenceGenerator(database.syncStateDao),
      outboxUploadsDao: database.outboxUploadsDao,
    );
    _incidentRepository = incidentRepository;
    final incidentRemoteDataSource = IncidentRemoteDataSourceImpl(apiClient);
    final pullUrgentIncidentsUseCase = PullUrgentIncidentsUseCase(
      incidentRepository,
      incidentRemoteDataSource,
    );
    _incidentBloc = IncidentBloc(
      pullUrgentIncidentsUseCase: pullUrgentIncidentsUseCase,
      acknowledgeIncidentUseCase:
          AcknowledgeIncidentUseCase(incidentRepository),
      getUrgentIncidentsUseCase:
          GetUrgentIncidentsUseCase(incidentRepository),
    );

    _recordFaceVerificationUseCase = RecordFaceVerificationUseCase(
      FaceVerificationRepositoryImpl(
        database.outboxDao,
        sequenceGenerator,
      ),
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
      incidentsDao: database.incidentsDao,
    );
    _syncBloc = SyncBloc(
      syncAllUseCase: SyncAllUseCase(syncRepository),
      getPendingCount: syncRepository.getPendingCount,
    );

    _authSyncSubscription = _authBloc.stream.listen((state) {
      if (state is Authenticated) {
        unawaited(_syncMasterThenOutbox());
        unawaited(registerSyncWorkManager());
      } else if (state is Unauthenticated) {
        unawaited(cancelSyncWorkManager());
      }
    });
    // Every local duty/patrol write that emits a state change asks sync to
    // coalesce a follow-up run. SyncBloc + repository single-flight prevent a
    // retry storm; retryable events are picked up by backoff/periodic sync.
    _dutySyncSubscription = _dutyBloc.stream.listen((_) => _requestSync());
    _patrolSyncSubscription = _patrolBloc.stream.listen((_) => _requestSync());

    _connectivitySyncBinder = ConnectivitySyncBinder(
      connectedStream: Connectivity().onConnectivityChanged.map(
            (results) => results.any(
              (result) => result != ConnectivityResult.none,
            ),
          ),
      requestSync: _requestSync,
    );
    unawaited(_connectivitySyncBinder!.start());

    _lifecycle = AppLifecycleListener(onResume: _requestSync);

    // FCM placeholder: Phase 3 menggantikan init() dengan registrasi
    // FirebaseMessaging. Payload insiden urgent memicu pull fallback.
    FcmPlaceholder.init();
    _fcmSubscription = FcmPlaceholder.messages.listen((_) {
      _incidentBloc.add(const RefreshUrgentIncidents());
    });
  }

  void _requestSync() {
    if (!widget.autoSync) return;
    if (_authBloc.state is! Authenticated) return;
    _syncBloc.add(const SyncRequested());
  }

  /// Master data ditarik lebih dulu agar outbox langsung punya referensi
  /// checkpoint/route/assignment terbaru. Kegagalan jaringan tidak fatal:
  /// aplikasi tetap memakai data lokal yang sudah ada.
  Future<void> _syncMasterThenOutbox() async {
    if (!widget.autoSync) return;
    try {
      await _syncMasterDataUseCase();
    } catch (_) {
      // Abaikan; sync berikutnya akan mencoba lagi.
    }
    _requestSync();
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    _authSyncSubscription?.cancel();
    _dutySyncSubscription?.cancel();
    _patrolSyncSubscription?.cancel();
    _fcmSubscription?.cancel();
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
          RepositoryProvider<IncidentRepository>.value(value: _incidentRepository),
          RepositoryProvider<RecordFaceVerificationUseCase>.value(
            value: _recordFaceVerificationUseCase,
          ),
        ],
        child: MaterialApp(
          title: 'SecPat',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme:
                ColorScheme.fromSeed(seedColor: const Color(0xFF1565C0)),
            useMaterial3: true,
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF1565C0),
              foregroundColor: Colors.white,
              elevation: 2,
            ),
          ),
          home: const AuthGate(),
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
        if (state is Authenticated) {
          return authenticatedBuilder?.call(context) ?? const MainShell();
        }
        return const LoginScreen();
      },
    );
  }
}
