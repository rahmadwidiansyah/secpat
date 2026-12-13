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
import 'package:secpat_mobile/features/tasks/presentation/screens/tasks_tab.dart';
import 'package:secpat_mobile/features/tasks/presentation/widgets/checkpoint_timeline.dart';
import 'package:secpat_mobile/features/tasks/presentation/widgets/slide_action_dock.dart';

class _MockDutyBloc extends Mock implements DutyBloc {}

class _MockPatrolBloc extends Mock implements PatrolBloc {}

DutyAssignment _assignment({
  required String id,
  required DateTime starts,
  required DateTime ends,
}) =>
    DutyAssignment(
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
    ValueChanged<DutyAssignment>? onStartRound,
    VoidCallback? onCompleteRound,
  }) =>
      TasksTab(
        onScan: (_) {},
        onCheckIn: onCheckIn ?? (_) {},
        onStartRound: onStartRound ?? (_) {},
        onCompleteRound: onCompleteRound ?? () {},
        onCheckOut: () {},
      );

  testWidgets('kartu Siap menampilkan tombol mulai dan kartu Terlewat tidak',
      (tester) async {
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
    expect(find.text('Mulai'), findsOneWidget);
  });

  testWidgets('dock mulai putaran memakai assignment aktif', (tester) async {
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
    await tester.pumpWidget(wrap(tab(onStartRound: (a) => started = a)));
    await tester.pump();

    expect(find.text('Geser untuk mulai putaran'), findsOneWidget);
    await tester.tap(find.byKey(SlideActionDock.thumbKey));
    await tester.pump();

    expect(started?.assignmentId, 'ready');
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

    expect(find.text('Jadwal sudah terlewat'), findsOneWidget);
  });

  testWidgets('semua checkpoint wajib selesai menampilkan selesaikan putaran',
      (tester) async {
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

    await tester.pumpWidget(wrap(tab()));
    await tester.pump();

    expect(find.textContaining('selesaikan putaran'), findsOneWidget);
  });

  testWidgets('timeline menandai checkpoint selesai dan wajib', (tester) async {
    await tester.pumpWidget(wrap(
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
    ));

    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.text('Wajib'), findsOneWidget);
    final scanButtons = tester.widgetList<IconButton>(find.byType(IconButton));
    expect(scanButtons.every((b) => b.onPressed == null), isTrue);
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
}
