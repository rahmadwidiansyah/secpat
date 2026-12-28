import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_assignment.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_session.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_bloc.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_state.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_bloc.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_event.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/route_checkpoint.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_state.dart';
import 'package:secpat_mobile/features/tasks/domain/route_round_progress.dart';
import 'package:secpat_mobile/features/tasks/presentation/screens/tasks_tab.dart';
import 'package:secpat_mobile/features/tasks/presentation/widgets/checkpoint_timeline.dart';
import 'package:secpat_mobile/features/tasks/presentation/widgets/slide_action_dock.dart';

class _MockDutyBloc extends Mock implements DutyBloc {}

class _MockPatrolBloc extends Mock implements PatrolBloc {}

DutyAssignment _assignment({
  required String id,
  required DateTime starts,
  required DateTime ends,
  List<AssignmentRoute>? routes,
}) => DutyAssignment(
  assignmentId: id,
  scheduleId: 'schedule-$id',
  guardUserId: 'guard-1',
  routeId: 'route-1',
  routeName: 'Rute $id',
  shiftName: 'Pagi',
  sequenceMode: 'fixed',
  routeVersion: 1,
  dutyDate: DateTime.utc(starts.year, starts.month, starts.day),
  startsAt: starts,
  endsAt: ends,
  windowStartAt: starts,
  windowEndAt: ends,
  expectedPatrolCount: 2,
  assignmentStatus: 'assigned',
  scheduleStatus: 'active',
  earlyStartMinutes: 30,
  lateGraceMinutes: 15,
  routes:
      routes ??
      [
        AssignmentRoute(
          routeId: 'route-1',
          routeName: 'Rute $id',
          expectedPatrolCount: 2,
        ),
      ],
);

void main() {
  late _MockDutyBloc dutyBloc;
  late _MockPatrolBloc patrolBloc;

  setUp(() {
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
  });

  Widget wrap(Widget child) => MultiBlocProvider(
    providers: [
      BlocProvider<DutyBloc>.value(value: dutyBloc),
      BlocProvider<PatrolBloc>.value(value: patrolBloc),
    ],
    child: MaterialApp(
      theme: buildAppTheme(Brightness.dark),
      home: Scaffold(body: child),
    ),
  );

  Widget tab({
    ValueChanged<DutyAssignment>? onCheckIn,
    StartRouteCallback? onStartRound,
    VoidCallback? onCompleteRound,
    Stream<Map<String, RouteRoundProgress>>? progress,
    bool onDuty = true,
    ValueChanged<bool>? onSetOnDuty,
    bool online = true,
  }) => TasksTab(
    onScan: (_) {},
    onCheckIn: onCheckIn ?? (_) {},
    onStartRound: onStartRound ?? (_, __) {},
    onCompleteRound: onCompleteRound ?? () {},
    onCheckOut: () {},
    onDuty: onDuty,
    onSetOnDuty: onSetOnDuty ?? (_) {},
    routeProgress: progress,
    online: online,
  );

  testWidgets('kartu Siap menampilkan tombol mulai dan kartu Terlewat tidak', (
    tester,
  ) async {
    final now = DateTime.now().toUtc();
    whenListen(
      dutyBloc,
      const Stream<DutyState>.empty(),
      initialState: SchedulesLoaded(
        schedules: [
          _assignment(
            id: 'ready',
            starts: now.subtract(const Duration(hours: 1)),
            ends: now.add(const Duration(hours: 4)),
          ),
          _assignment(
            id: 'expired',
            starts: now.subtract(const Duration(hours: 6)),
            ends: now.subtract(const Duration(hours: 2)),
          ),
        ],
      ),
    );

    await tester.pumpWidget(wrap(tab()));
    await tester.pump();

    expect(find.text('Siap'), findsOneWidget);
    expect(find.text('Terlewat'), findsOneWidget);
    expect(find.text('Mulai tugas'), findsOneWidget);
  });

  testWidgets('offline menonaktifkan mulai tugas dengan alasan koneksi', (
    tester,
  ) async {
    final now = DateTime.now().toUtc();
    whenListen(
      dutyBloc,
      const Stream<DutyState>.empty(),
      initialState: SchedulesLoaded(
        schedules: [
          _assignment(
            id: 'ready',
            starts: now.subtract(const Duration(hours: 1)),
            ends: now.add(const Duration(hours: 4)),
          ),
        ],
      ),
    );

    await tester.pumpWidget(wrap(tab(online: false)));
    await tester.pump();

    expect(
      find.text('Mulai tugas memerlukan koneksi internet'),
      findsOneWidget,
    );
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Mulai tugas'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('reconnect mengevaluasi ulang tombol mulai tugas', (
    tester,
  ) async {
    final now = DateTime.now().toUtc();
    whenListen(
      dutyBloc,
      const Stream<DutyState>.empty(),
      initialState: SchedulesLoaded(
        schedules: [
          _assignment(
            id: 'ready',
            starts: now.subtract(const Duration(hours: 1)),
            ends: now.add(const Duration(hours: 4)),
          ),
        ],
      ),
    );

    await tester.pumpWidget(wrap(tab(online: false)));
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Mulai tugas'),
          )
          .onPressed,
      isNull,
    );

    await tester.pumpWidget(wrap(tab(online: true)));
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Mulai tugas'),
          )
          .onPressed,
      isNotNull,
    );
  });

  testWidgets(
    'penolakan server ditampilkan sebagai error, bukan daftar kosong',
    (tester) async {
      whenListen(
        dutyBloc,
        const Stream<DutyState>.empty(),
        initialState: const DutyError(
          'Check-in gagal: OFFLINE_DUTY_START: Mulai tugas memerlukan koneksi internet',
        ),
      );

      await tester.pumpWidget(wrap(tab()));
      await tester.pump();

      expect(find.textContaining('Check-in gagal'), findsOneWidget);
      expect(find.text('Tidak ada jadwal patroli hari ini.'), findsNothing);
    },
  );

  testWidgets('kartu menampilkan progres putaran per rute', (tester) async {
    final now = DateTime.now().toUtc();
    whenListen(
      dutyBloc,
      const Stream<DutyState>.empty(),
      initialState: SchedulesLoaded(
        schedules: [
          _assignment(
            id: 'ready',
            starts: now.subtract(const Duration(hours: 1)),
            ends: now.add(const Duration(hours: 4)),
          ),
        ],
      ),
    );
    await tester.pumpWidget(
      wrap(
        tab(
          progress: Stream.value(const {
            'ready|route-1': RouteRoundProgress(completedRounds: 1),
          }),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('1/2 putaran'), findsOneWidget);
    expect(find.text('Mulai tugas'), findsOneWidget);
  });

  testWidgets('target putaran tercapai ditandai selesai tanpa ulangi', (
    tester,
  ) async {
    final now = DateTime.now().toUtc();
    whenListen(
      dutyBloc,
      const Stream<DutyState>.empty(),
      initialState: SchedulesLoaded(
        schedules: [
          _assignment(
            id: 'ready',
            starts: now.subtract(const Duration(hours: 1)),
            ends: now.add(const Duration(hours: 4)),
          ),
        ],
        activeDutySession: DutySession(
          id: 'ds-1',
          assignmentId: 'ready',
          guardUserId: 'guard-1',
          deviceId: 'dev-1',
          status: 'active',
          checkInDeviceAt: now,
        ),
      ),
    );
    await tester.pumpWidget(
      wrap(
        tab(
          progress: Stream.value(const {
            'ready|route-1': RouteRoundProgress(completedRounds: 2),
          }),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Selesai'), findsOneWidget);
    expect(find.text('Ulangi'), findsNothing);
    expect(find.text('Mulai patroli'), findsNothing);
  });

  testWidgets('kartu dengan target tercapai ditandai selesai dan tidak bisa dimulai lagi', (
    tester,
  ) async {
    final now = DateTime.now().toUtc();
    whenListen(
      dutyBloc,
      const Stream<DutyState>.empty(),
      initialState: SchedulesLoaded(
        schedules: [
          _assignment(
            id: 'ready',
            starts: now.subtract(const Duration(hours: 1)),
            ends: now.add(const Duration(hours: 4)),
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      wrap(
        tab(
          progress: Stream.value(const {
            'ready|route-1': RouteRoundProgress(completedRounds: 2),
          }),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('2/2 putaran · target tercapai'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Mulai tugas'), findsNothing);
  });

  testWidgets('tombol mulai patroli memakai assignment aktif dan konfirmasi', (
    tester,
  ) async {
    final now = DateTime.now().toUtc();
    final assignment = _assignment(
      id: 'ready',
      starts: now.subtract(const Duration(hours: 1)),
      ends: now.add(const Duration(hours: 4)),
    );
    whenListen(
      dutyBloc,
      const Stream<DutyState>.empty(),
      initialState: SchedulesLoaded(
        schedules: [assignment],
        activeDutySession: DutySession(
          id: 'ds-1',
          assignmentId: 'ready',
          guardUserId: 'guard-1',
          deviceId: 'dev-1',
          status: 'active',
          checkInDeviceAt: now,
        ),
      ),
    );

    DutyAssignment? started;
    AssignmentRoute? startedRoute;
    await tester.pumpWidget(
      wrap(
        tab(
          onStartRound: (a, route) {
            started = a;
            startedRoute = route;
          },
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Mulai patroli'), findsOneWidget);
    await tester.tap(find.text('Mulai patroli'));
    await tester.pump();

    expect(find.text('Mulai patroli?'), findsOneWidget);
    expect(started, isNull);

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Mulai patroli'),
      ),
    );
    await tester.pump();

    expect(started?.assignmentId, 'ready');
    expect(startedRoute?.routeId, 'route-1');
  });

  testWidgets('tidak ada dock aktif saat jadwal terlewat', (tester) async {
    final now = DateTime.now().toUtc();
    whenListen(
      dutyBloc,
      const Stream<DutyState>.empty(),
      initialState: SchedulesLoaded(
        schedules: [
          _assignment(
            id: 'expired',
            starts: now.subtract(const Duration(hours: 6)),
            ends: now.subtract(const Duration(hours: 2)),
          ),
        ],
      ),
    );

    await tester.pumpWidget(wrap(tab()));
    await tester.pump();

    // Tanpa Siaga hanya jadwal yang terlihat; label status ada di kartu.
    expect(find.text('Terlewat'), findsOneWidget);
    expect(find.byType(SlideActionDock), findsNothing);
  });

  testWidgets('saat siaga tidak ada slider', (tester) async {
    final now = DateTime.now().toUtc();
    whenListen(
      dutyBloc,
      const Stream<DutyState>.empty(),
      initialState: SchedulesLoaded(
        schedules: [
          _assignment(
            id: 'ready',
            starts: now.subtract(const Duration(hours: 1)),
            ends: now.add(const Duration(hours: 4)),
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      wrap(
        tab(
          progress: Stream.value(const {
            'ready|route-1': RouteRoundProgress(completedRounds: 2),
          }),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(SlideActionDock), findsNothing);
    expect(find.text('2/2 putaran · target tercapai'), findsOneWidget);
  });

  testWidgets('saat tidak siaga, slider menawarkan Siaga dan mulai nonaktif', (
    tester,
  ) async {
    final now = DateTime.now().toUtc();
    whenListen(
      dutyBloc,
      const Stream<DutyState>.empty(),
      initialState: SchedulesLoaded(
        schedules: [
          _assignment(
            id: 'ready',
            starts: now.subtract(const Duration(hours: 1)),
            ends: now.add(const Duration(hours: 4)),
          ),
        ],
      ),
    );

    bool? toggled;
    await tester.pumpWidget(
      wrap(tab(onDuty: false, onSetOnDuty: (value) => toggled = value)),
    );
    await tester.pump();

    expect(find.text('Geser untuk Siaga'), findsOneWidget);
    expect(find.text('Geser untuk mulai tugas'), findsNothing);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);

    await tester.tap(find.byKey(SlideActionDock.thumbKey));
    await tester.pump();
    expect(toggled, isTrue);
  });

  testWidgets('saat on duty, tombol mulai pada kartu melakukan check-in', (
    tester,
  ) async {
    final now = DateTime.now().toUtc();
    whenListen(
      dutyBloc,
      const Stream<DutyState>.empty(),
      initialState: SchedulesLoaded(
        schedules: [
          _assignment(
            id: 'ready',
            starts: now.subtract(const Duration(hours: 1)),
            ends: now.add(const Duration(hours: 4)),
          ),
        ],
      ),
    );

    DutyAssignment? checkedIn;
    await tester.pumpWidget(
      wrap(tab(onCheckIn: (assignment) => checkedIn = assignment)),
    );
    await tester.pump();

    await tester.tap(find.text('Mulai tugas'));
    await tester.pump();

    expect(checkedIn?.assignmentId, 'ready');
  });

  testWidgets('semua checkpoint wajib selesai menampilkan selesaikan putaran', (
    tester,
  ) async {
    final now = DateTime.now().toUtc();
    whenListen(
      dutyBloc,
      const Stream<DutyState>.empty(),
      initialState: SchedulesLoaded(
        schedules: [
          _assignment(
            id: 'ready',
            starts: now.subtract(const Duration(hours: 1)),
            ends: now.add(const Duration(hours: 4)),
          ),
        ],
        activeDutySession: DutySession(
          id: 'ds-1',
          assignmentId: 'ready',
          guardUserId: 'guard-1',
          deviceId: 'dev-1',
          status: 'active',
          checkInDeviceAt: now,
        ),
      ),
    );
    whenListen(
      patrolBloc,
      const Stream<PatrolState>.empty(),
      initialState: PatrolActive(
        patrolSession: const PatrolSession(
          id: 'ps-1',
          dutySessionId: 'ds-1',
          guardUserId: 'guard-1',
          assignmentId: 'ready',
          routeId: 'route-1',
          routeVersionSnapshot: 1,
          runNumber: 1,
          sequenceModeSnapshot: 'fixed',
          status: 'active',
        ),
        routeCheckpoints: const [
          RouteCheckpoint(
            id: 'rc-1',
            routeId: 'route-1',
            checkpointId: 'cp-1',
            sequenceOrder: 1,
            isRequired: true,
            photoRequired: false,
            checkpointCode: 'CP-1',
            checkpointName: 'Pos Satu',
          ),
        ],
        completedEvents: [
          PatrolEvent(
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

    var completed = false;
    await tester.pumpWidget(wrap(tab(onCompleteRound: () => completed = true)));
    await tester.pump();

    expect(find.text('Selesaikan Putaran'), findsOneWidget);

    await tester.tap(find.text('Selesaikan Putaran'));
    await tester.pump();
    expect(completed, isFalse, reason: 'belum boleh tanpa konfirmasi');
    await tester.tap(find.widgetWithText(FilledButton, 'Selesaikan'));
    await tester.pump();
    expect(completed, isTrue);
  });

  testWidgets('timeline menandai checkpoint selesai dan opsional', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        CheckpointTimeline(
          checkpoints: [
            RouteCheckpoint(
              id: 'rc-1',
              routeId: 'route-1',
              checkpointId: 'cp-1',
              sequenceOrder: 1,
              isRequired: true,
              photoRequired: false,
              checkpointCode: 'CP-1',
              checkpointName: 'Pos Satu',
            ),
            RouteCheckpoint(
              id: 'rc-2',
              routeId: 'route-1',
              checkpointId: 'cp-2',
              sequenceOrder: 2,
              isRequired: false,
              photoRequired: false,
              checkpointCode: 'CP-2',
              checkpointName: 'Pos Dua',
            ),
          ],
          doneCheckpointIds: {'cp-1'},
          onScan: (_) {},
          enabled: false,
        ),
      ),
    );

    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.text('Wajib'), findsNothing);
    expect(find.text('Opsional'), findsOneWidget);
    final inkWells = tester.widgetList<InkWell>(find.byType(InkWell));
    expect(inkWells.every((w) => w.onTap == null), isTrue);
  });

  testWidgets('daftar kosong menampilkan pesan jujur', (tester) async {
    whenListen(
      dutyBloc,
      const Stream<DutyState>.empty(),
      initialState: const SchedulesLoaded(schedules: []),
    );

    await tester.pumpWidget(wrap(tab()));
    await tester.pump();

    expect(find.text('Tidak ada jadwal patroli hari ini.'), findsOneWidget);
  });

  testWidgets('rute lain hanya tampil progresnya saat satu rute berjalan', (
    tester,
  ) async {
    final now = DateTime.now().toUtc();
    whenListen(
      dutyBloc,
      const Stream<DutyState>.empty(),
      initialState: SchedulesLoaded(
        schedules: [
          _assignment(
            id: 'ready',
            starts: now.subtract(const Duration(hours: 1)),
            ends: now.add(const Duration(hours: 4)),
            routes: const [
              AssignmentRoute(
                routeId: 'route-1',
                routeName: 'Rute Satu',
                expectedPatrolCount: 2,
              ),
              AssignmentRoute(
                routeId: 'route-2',
                routeName: 'Rute Dua',
                expectedPatrolCount: 1,
              ),
            ],
          ),
        ],
        activeDutySession: DutySession(
          id: 'ds-1',
          assignmentId: 'ready',
          guardUserId: 'guard-1',
          deviceId: 'dev-1',
          status: 'active',
          checkInDeviceAt: now,
        ),
      ),
    );
    whenListen(
      patrolBloc,
      const Stream<PatrolState>.empty(),
      initialState: PatrolActive(
        patrolSession: const PatrolSession(
          id: 'ps-1',
          dutySessionId: 'ds-1',
          guardUserId: 'guard-1',
          assignmentId: 'ready',
          routeId: 'route-1',
          routeVersionSnapshot: 1,
          runNumber: 1,
          sequenceModeSnapshot: 'fixed',
          status: 'active',
        ),
        routeCheckpoints: const [],
        completedEvents: const [],
      ),
    );

    await tester.pumpWidget(wrap(tab()));
    await tester.pump();

    expect(find.text('Rute Satu'), findsOneWidget);
    expect(find.text('Putaran 1/2 · 0/0 checkpoint'), findsOneWidget);
    expect(find.text('Rute Dua: 0/1 putaran'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Mulai patroli'), findsNothing);
  });
}
