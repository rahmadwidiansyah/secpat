import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:secpat_mobile/core/database/app_database.dart'
    hide DutySession, Incident, SyncState, User;
import 'package:secpat_mobile/core/notifications/incident_deep_links.dart';
import 'package:secpat_mobile/features/auth/domain/entities/user.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_session.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_bloc.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_event.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_state.dart';
import 'package:secpat_mobile/features/incident/presentation/bloc/incident_bloc.dart';
import 'package:secpat_mobile/features/incident/data/repositories/sos_repository.dart';
import 'package:secpat_mobile/features/incident/data/models/incident_detail.dart';
import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';
import 'package:secpat_mobile/features/incident/domain/repositories/incident_repository.dart';
import 'package:secpat_mobile/features/incident/presentation/screens/incident_feed_screen.dart';
import 'package:secpat_mobile/features/incident/presentation/widgets/incident_detail_sheet.dart';
import 'package:secpat_mobile/features/map/presentation/screens/map_tab.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_bloc.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_event.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_event.dart'
    as patrol_entity;
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart'
    as patrol_entity;
import 'package:secpat_mobile/features/patrol/domain/entities/route_checkpoint.dart'
    as patrol_entity;
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_state.dart';
import 'package:secpat_mobile/features/presence/data/presence_repository.dart';
import 'package:secpat_mobile/features/shell/presentation/screens/main_shell.dart';
import 'package:secpat_mobile/features/shell/presentation/widgets/identity_header.dart';
import 'package:secpat_mobile/features/shell/presentation/screens/profile_screen.dart';
import 'package:secpat_mobile/features/tasks/presentation/screens/task_history_screen.dart';
import 'package:secpat_mobile/features/tasks/presentation/screens/tasks_tab.dart';
import 'package:secpat_mobile/features/sync/presentation/bloc/sync_bloc.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockDutyBloc extends Mock implements DutyBloc {}

class _MockPatrolBloc extends Mock implements PatrolBloc {}

class _MockSyncBloc extends Mock implements SyncBloc {}

class _MockIncidentBloc extends Mock implements IncidentBloc {}

class _MockIncidentRepository extends Mock implements IncidentRepository {}

class _MockPresenceRepository extends Mock implements PresenceRepository {}

class _MockSosRepository extends Mock implements SosRepository {}

void main() {
  const user = User(
    id: 'guard-1',
    name: 'Guard Satu',
    username: 'guard1',
    role: 'guard',
    status: 'active',
  );

  late _MockAuthBloc authBloc;
  late _MockDutyBloc dutyBloc;
  late _MockPatrolBloc patrolBloc;
  late _MockSyncBloc syncBloc;
  late _MockIncidentBloc incidentBloc;
  late _MockIncidentRepository incidentRepository;
  late _MockPresenceRepository presenceRepository;
  late _MockSosRepository sosRepository;

  setUp(() {
    authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: const Authenticated(user: user),
    );

    dutyBloc = _MockDutyBloc();
    whenListen(
      dutyBloc,
      const Stream<DutyState>.empty(),
      initialState: const DutyInitial(),
    );

    patrolBloc = _MockPatrolBloc();
    whenListen(
      patrolBloc,
      const Stream<PatrolState>.empty(),
      initialState: const PatrolInitial(),
    );

    syncBloc = _MockSyncBloc();
    whenListen(
      syncBloc,
      const Stream<SyncState>.empty(),
      initialState: const SyncState(),
    );

    incidentBloc = _MockIncidentBloc();
    whenListen(
      incidentBloc,
      Stream<IncidentState>.value(
        const IncidentState(status: IncidentStatus.loaded),
      ),
      initialState: const IncidentState(),
    );

    sosRepository = _MockSosRepository();
    presenceRepository = _MockPresenceRepository();
    when(() => presenceRepository.isOnDuty()).thenAnswer((_) async => false);
    when(() => presenceRepository.refresh()).thenAnswer((_) async => false);
    when(() => presenceRepository.setOnDuty(any())).thenAnswer(
      (invocation) async =>
          PresenceResult(online: invocation.positionalArguments.first as bool),
    );

    incidentRepository = _MockIncidentRepository();
    when(() => incidentRepository.getPriorities()).thenAnswer((_) async => []);
    when(
      () => incidentRepository.getIncidentHistory(userId: any(named: 'userId')),
    ).thenAnswer((_) async => []);
  });

  Widget harness({AppDatabase? database, IncidentDeepLinks? deepLinks}) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: authBloc),
        BlocProvider<DutyBloc>.value(value: dutyBloc),
        BlocProvider<PatrolBloc>.value(value: patrolBloc),
        BlocProvider<SyncBloc>.value(value: syncBloc),
        BlocProvider<IncidentBloc>.value(value: incidentBloc),
      ],
      child: MultiRepositoryProvider(
        providers: [
          RepositoryProvider<IncidentRepository>.value(
            value: incidentRepository,
          ),
          RepositoryProvider<PresenceRepository>.value(
            value: presenceRepository,
          ),
          RepositoryProvider<SosRepository>.value(value: sosRepository),
        ],
        child: MaterialApp(
          home: MainShell(database: database, deepLinks: deepLinks),
        ),
      ),
    );
  }

  testWidgets('dua tab atas mengganti konten tanpa membuang kamera peta', (
    tester,
  ) async {
    await tester.pumpWidget(harness());
    await tester.pump();

    expect(find.text('Peta'), findsOneWidget);
    expect(find.text('Tugas'), findsOneWidget);

    final mapTab = tester.widget<MapTab>(
      find.byType(MapTab, skipOffstage: false),
    );
    mapTab.controller.setYaw(0.5);
    final yaw = mapTab.controller.camera.yaw;

    await tester.tap(find.text('Tugas'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Peta'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final same = tester.widget<MapTab>(
      find.byType(MapTab, skipOffstage: false),
    );
    expect(same.controller.camera.yaw, yaw);
  });

  testWidgets('drawer memuat semua tujuan lama', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pump();

    await tester.tap(find.byTooltip('Buka menu'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Semua Laporan Insiden'), findsOneWidget);
    expect(find.text('Inbox Darurat'), findsNothing);
    expect(find.text('Profil & Verifikasi Wajah'), findsOneWidget);
    expect(find.text('Jadwal & Tugas'), findsOneWidget);
    expect(find.text('Panggil Posko (SOS)'), findsOneWidget);
    expect(find.text('Security'), findsWidgets);
    expect(find.text('guard'), findsNothing);
  });

  testWidgets('badge darurat header membuka laporan filter Darurat', (
    tester,
  ) async {
    final urgent = Incident(
      id: 'inc-urgent',
      reportNumber: 'INC-URGENT',
      title: 'Kebakaran dapur',
      description: 'Asap tebal',
      status: 'submitted',
      priorityId: 'priority-urgent',
      reporterUserId: 'guard-1',
      idempotencyKey: 'idem-urgent',
    );
    whenListen(
      incidentBloc,
      Stream<IncidentState>.value(
        IncidentState(
          status: IncidentStatus.loaded,
          urgentIncidents: [urgent],
        ),
      ),
      initialState: IncidentState(
        status: IncidentStatus.loaded,
        urgentIncidents: [urgent],
      ),
    );

    await tester.pumpWidget(harness());
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('header-urgent-badge')));
    await tester.pumpAndSettle();

    final feed = tester.widget<IncidentFeedScreen>(
      find.byType(IncidentFeedScreen),
    );
    expect(feed.initialFilter, IncidentFilter.urgent);
    expect(find.text('Kebakaran dapur'), findsOneWidget);
  });

  testWidgets('Jadwal & Tugas membuka daftar per tanggal', (tester) async {
    final database = AppDatabase.forTesting();
    addTearDown(database.close);
    await tester.pumpWidget(harness(database: database));
    await tester.pump();

    await tester.tap(find.byTooltip('Buka menu'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Jadwal & Tugas'));
    await tester.pumpAndSettle();

    expect(find.byType(TaskHistoryScreen), findsOneWidget);
    expect(find.text('Hari ini'), findsWidgets);
    expect(find.byType(TasksTab), findsNothing);
  });

  testWidgets('drawer membuka layar profil lama sebagai rute', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pump();

    await tester.tap(find.byTooltip('Buka menu'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Profil & Verifikasi Wajah'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.byType(MainShell), findsOneWidget);
  });

  testWidgets('SOS memakai dialog konfirmasi, bukan panggilan langsung', (
    tester,
  ) async {
    await tester.pumpWidget(harness());
    await tester.pump();

    await tester.tap(find.byTooltip('Buka menu'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Panggil Posko (SOS)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Batal'), findsOneWidget);
    expect(find.text('Kirim SOS'), findsWidgets);
    expect(find.text('Telepon 110'), findsNothing);
  });

  testWidgets('bottom nav tidak ada lagi', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pump();

    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('shell memuat jadwal dan sesi aktif sekali per pengguna', (
    tester,
  ) async {
    await tester.pumpWidget(harness());
    await tester.pump();

    verify(() => dutyBloc.add(const LoadSchedules('guard-1'))).called(1);
    verify(
      () =>
          dutyBloc.add(const ActiveDutySessionSubscriptionRequested('guard-1')),
    ).called(1);
    verify(() => patrolBloc.add(const ActivePatrolSessionLoaded('guard-1')))
        .called(1);
    verify(
      () => patrolBloc.add(
        const ActivePatrolSessionSubscriptionRequested('guard-1'),
      ),
    ).called(1);
  });

  testWidgets('badge header mengikuti presence online', (tester) async {
    when(() => presenceRepository.refresh()).thenAnswer((_) async => true);

    await tester.pumpWidget(harness());
    await tester.pump();

    expect(find.text('Online'), findsOneWidget);
    verify(() => presenceRepository.refresh()).called(1);
  });

  testWidgets('saat patroli aktif header hanya menampilkan status patroli', (
    tester,
  ) async {
    whenListen(
      dutyBloc,
      const Stream<DutyState>.empty(),
      initialState: DutyActive(
        DutySession(
          id: 'ds-1',
          assignmentId: 'as-1',
          guardUserId: 'guard-1',
          deviceId: 'dev-1',
          status: 'active',
        ),
      ),
    );
    whenListen(
      patrolBloc,
      const Stream<PatrolState>.empty(),
      initialState: PatrolActive(
        patrolSession: const patrol_entity.PatrolSession(
          id: 'ps-1',
          dutySessionId: 'ds-1',
          guardUserId: 'guard-1',
          assignmentId: 'as-1',
          routeId: 'route-1',
          routeVersionSnapshot: 1,
          runNumber: 1,
          sequenceModeSnapshot: 'fixed',
          status: 'active',
        ),
        routeCheckpoints: const [
          patrol_entity.RouteCheckpoint(
            id: 'rc-1',
            routeId: 'route-1',
            checkpointId: 'cp-1',
            sequenceOrder: 1,
            isRequired: true,
            photoRequired: false,
          ),
          patrol_entity.RouteCheckpoint(
            id: 'rc-2',
            routeId: 'route-1',
            checkpointId: 'cp-2',
            sequenceOrder: 2,
            isRequired: true,
            photoRequired: false,
          ),
        ],
        completedEvents: const [],
      ),
    );

    await tester.pumpWidget(harness());
    await tester.pump();

    final header = find.byType(IdentityHeader);
    expect(
      find.descendant(of: header, matching: find.text('Sedang patroli')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: header, matching: find.text('0/2')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: header, matching: find.text('Sedang bertugas')),
      findsNothing,
    );
  });

  testWidgets('tanpa patroli aktif header tidak menampilkan baris checkpoint', (
    tester,
  ) async {
    whenListen(
      dutyBloc,
      const Stream<DutyState>.empty(),
      initialState: DutyActive(
        DutySession(
          id: 'ds-1',
          assignmentId: 'as-1',
          guardUserId: 'guard-1',
          deviceId: 'dev-1',
          status: 'active',
        ),
      ),
    );

    await tester.pumpWidget(harness());
    await tester.pump();

    final header = find.byType(IdentityHeader);
    expect(
      find.descendant(of: header, matching: find.text('Sedang bertugas')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: header, matching: find.text('Sedang patroli')),
      findsNothing,
    );
    expect(
      find.descendant(of: header, matching: find.text('–')),
      findsNothing,
    );
  });

  testWidgets('sesi patroli yang dipulihkan tampil sebagai putaran aktif', (
    tester,
  ) async {
    whenListen(
      patrolBloc,
      const Stream<PatrolState>.empty(),
      initialState: PatrolActive(
        patrolSession: const patrol_entity.PatrolSession(
          id: 'ps-1',
          dutySessionId: 'ds-1',
          guardUserId: 'guard-1',
          assignmentId: 'as-1',
          routeId: 'route-1',
          routeVersionSnapshot: 1,
          runNumber: 1,
          sequenceModeSnapshot: 'fixed',
          status: 'active',
        ),
        routeCheckpoints: const [
          patrol_entity.RouteCheckpoint(
            id: 'rc-1',
            routeId: 'route-1',
            checkpointId: 'cp-1',
            sequenceOrder: 1,
            isRequired: true,
            photoRequired: false,
          ),
          patrol_entity.RouteCheckpoint(
            id: 'rc-2',
            routeId: 'route-1',
            checkpointId: 'cp-2',
            sequenceOrder: 2,
            isRequired: true,
            photoRequired: false,
          ),
        ],
        completedEvents: [
          patrol_entity.PatrolEvent(
            id: 'ev-1',
            patrolSessionId: 'ps-1',
            checkpointId: 'cp-1',
            guardUserId: 'guard-1',
            sequenceNumber: 1,
            scannedAtDevice: DateTime.utc(2026, 12, 12),
            photoRequired: false,
            status: 'pending',
            idempotencyKey: 'idem-1',
          ),
        ],
      ),
    );

    await tester.pumpWidget(harness());
    await tester.pump();

    expect(find.text('1/2'), findsOneWidget);
  });

  testWidgets('deep-link notifikasi membuka detail insiden by id', (
    tester,
  ) async {
    final links = IncidentDeepLinks();
    addTearDown(links.dispose);
    when(() => incidentRepository.getIncidentDetail('inc-99')).thenAnswer(
      (_) async => IncidentDetail(
        incident: Incident(
          id: 'inc-99',
          title: 'Pagar timur rusak',
          description: 'Laporan uji',
          status: 'submitted',
          reporterUserId: 'guard-1',
          idempotencyKey: 'idem-99',
        ),
        isUrgent: true,
      ),
    );

    await tester.pumpWidget(harness(deepLinks: links));
    await tester.pump();

    links.open('inc-99');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    verify(() => incidentRepository.getIncidentDetail('inc-99')).called(1);
    expect(find.byType(IncidentDetailSheet), findsOneWidget);
    expect(find.text('Pagar timur rusak'), findsWidgets);
  });
}
