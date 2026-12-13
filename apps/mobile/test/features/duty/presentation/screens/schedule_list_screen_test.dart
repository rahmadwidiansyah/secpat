import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_assignment.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_bloc.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_state.dart';
import 'package:secpat_mobile/features/duty/presentation/screens/schedule_list_screen.dart';

class _MockDutyBloc extends Mock implements DutyBloc {}

void main() {
  final schedule = DutyAssignment(
    assignmentId: 'assignment-1',
    scheduleId: 'schedule-1',
    guardUserId: 'guard-1',
    routeId: 'route-1',
    routeName: 'Rute Utama',
    shiftName: 'Pagi',
    sequenceMode: 'fixed',
    routeVersion: 1,
    dutyDate: DateTime.utc(2026, 12, 7),
    startsAt: DateTime.utc(2026, 12, 7, 8),
    endsAt: DateTime.utc(2026, 12, 7, 16),
    windowStartAt: DateTime.utc(2026, 12, 7, 7),
    windowEndAt: DateTime.utc(2026, 12, 7, 17),
    expectedPatrolCount: 2,
    assignmentStatus: 'active',
    scheduleStatus: 'published',
    earlyStartMinutes: 30,
    lateGraceMinutes: 30,
  );

  testWidgets('renders the schedule route, shift and patrol target',
      (tester) async {
    final bloc = _MockDutyBloc();
    whenListen(
      bloc,
      Stream<DutyState>.value(
        SchedulesLoaded(schedules: [schedule]),
      ),
      initialState: const DutyInitial(),
    );

    await tester.pumpWidget(
      BlocProvider<DutyBloc>.value(
        value: bloc,
        child: const MaterialApp(
          home: ScheduleListScreen(
            guardUserId: 'guard-1',
            deviceId: 'device-1',
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Rute Utama'), findsOneWidget);
    expect(find.textContaining('Pagi'), findsWidgets);
    expect(find.textContaining('2 putaran'), findsOneWidget);
  });

  testWidgets('enables check-in for an assignment the server marks assigned',
      (tester) async {
    final now = DateTime.now();
    final assignedSchedule = DutyAssignment(
      assignmentId: 'assignment-assigned',
      scheduleId: 'schedule-1',
      guardUserId: 'guard-1',
      routeId: 'route-1',
      routeName: 'Rute Utama',
      shiftName: 'Pagi',
      sequenceMode: 'fixed',
      routeVersion: 1,
      dutyDate: DateTime.utc(now.year, now.month, now.day),
      startsAt: now.subtract(const Duration(minutes: 30)),
      endsAt: now.add(const Duration(hours: 7)),
      windowStartAt: now.subtract(const Duration(minutes: 30)),
      windowEndAt: now.add(const Duration(hours: 7)),
      expectedPatrolCount: 2,
      assignmentStatus: 'assigned',
      scheduleStatus: 'published',
      earlyStartMinutes: 30,
      lateGraceMinutes: 30,
    );
    final bloc = _MockDutyBloc();
    whenListen(
      bloc,
      Stream<DutyState>.value(
        SchedulesLoaded(schedules: [assignedSchedule]),
      ),
      initialState: const DutyInitial(),
    );

    await tester.pumpWidget(
      BlocProvider<DutyBloc>.value(
        value: bloc,
        child: const MaterialApp(
          home: ScheduleListScreen(
            guardUserId: 'guard-1',
            deviceId: 'device-1',
          ),
        ),
      ),
    );
    await tester.pump();

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Check-in'),
    );
    expect(button.onPressed, isNotNull);
  });

  testWidgets('shows an empty state when there are no schedules', (tester) async {
    final bloc = _MockDutyBloc();
    whenListen(
      bloc,
      Stream<DutyState>.value(const SchedulesLoaded(schedules: [])),
      initialState: const DutyInitial(),
    );

    await tester.pumpWidget(
      BlocProvider<DutyBloc>.value(
        value: bloc,
        child: const MaterialApp(
          home: ScheduleListScreen(
            guardUserId: 'guard-1',
            deviceId: 'device-1',
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.textContaining('Tidak ada jadwal'), findsOneWidget);
  });
}
