import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_assignment.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_session.dart';
import 'package:secpat_mobile/features/duty/domain/repositories/duty_repository.dart';
import 'package:secpat_mobile/features/duty/domain/usecases/check_in_usecase.dart';
import 'package:secpat_mobile/features/duty/domain/usecases/check_out_usecase.dart';
import 'package:secpat_mobile/features/duty/domain/usecases/get_active_duty_session_usecase.dart';
import 'package:secpat_mobile/features/duty/domain/usecases/get_today_schedules_usecase.dart';
import 'package:secpat_mobile/features/duty/domain/usecases/watch_active_duty_session_usecase.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_bloc.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_event.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_state.dart';

class MockDutyRepository extends Mock implements DutyRepository {}
class MockCheckInUseCase extends Mock implements CheckInUseCase {}
class MockCheckOutUseCase extends Mock implements CheckOutUseCase {}
class MockGetActiveDutySessionUseCase extends Mock implements GetActiveDutySessionUseCase {}
class MockWatchActiveDutySessionUseCase extends Mock implements WatchActiveDutySessionUseCase {}
class MockGetTodaySchedulesUseCase extends Mock implements GetTodaySchedulesUseCase {}

void main() {
  late DutyBloc dutyBloc;
  late MockCheckInUseCase mockCheckInUseCase;
  late MockCheckOutUseCase mockCheckOutUseCase;
  late MockGetActiveDutySessionUseCase mockGetActiveDutySessionUseCase;
  late MockWatchActiveDutySessionUseCase mockWatchActiveDutySessionUseCase;
  late MockGetTodaySchedulesUseCase mockGetTodaySchedulesUseCase;

  setUp(() {
    mockCheckInUseCase = MockCheckInUseCase();
    mockCheckOutUseCase = MockCheckOutUseCase();
    mockGetActiveDutySessionUseCase = MockGetActiveDutySessionUseCase();
    mockWatchActiveDutySessionUseCase = MockWatchActiveDutySessionUseCase();
    mockGetTodaySchedulesUseCase = MockGetTodaySchedulesUseCase();

    dutyBloc = DutyBloc(
      checkInUseCase: mockCheckInUseCase,
      checkOutUseCase: mockCheckOutUseCase,
      getActiveDutySessionUseCase: mockGetActiveDutySessionUseCase,
      watchActiveDutySessionUseCase: mockWatchActiveDutySessionUseCase,
      getTodaySchedulesUseCase: mockGetTodaySchedulesUseCase,
    );
  });

  tearDown(() {
    dutyBloc.close();
  });

  group('DutyBloc', () {
    const testDutySession = DutySession(
      id: 'duty-1',
      assignmentId: 'assignment-1',
      guardUserId: 'guard-1',
      deviceId: 'device-1',
      status: 'active',
      checkInDeviceAt: null,
    );

    const completedDutySession = DutySession(
      id: 'duty-1',
      assignmentId: 'assignment-1',
      guardUserId: 'guard-1',
      deviceId: 'device-1',
      status: 'completed',
      checkInDeviceAt: null,
      checkOutDeviceAt: null,
    );

    final testDutyAssignment = DutyAssignment(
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

    blocTest<DutyBloc, DutyState>(
      'emits [DutyCheckInProgress, DutyActive] on successful check-in',
      build: () {
        when(() => mockCheckInUseCase(
              assignmentId: 'assignment-1',
              guardUserId: 'guard-1',
              deviceId: 'device-1',
              checkInAt: any(named: 'checkInAt'),
            )).thenAnswer((_) async => testDutySession);
        return dutyBloc;
      },
      act: (bloc) => bloc.add(CheckInRequested(
        assignmentId: 'assignment-1',
        guardUserId: 'guard-1',
        deviceId: 'device-1',
      )),
      expect: () => [
        isA<DutyCheckInProgress>(),
        isA<DutyActive>().having((s) => s.dutySession.id, 'dutySession.id', 'duty-1'),
      ],
    );

    blocTest<DutyBloc, DutyState>(
      'emits [DutyCheckInProgress, DutyError] on failed check-in',
      build: () {
        when(() => mockCheckInUseCase(
              assignmentId: 'assignment-1',
              guardUserId: 'guard-1',
              deviceId: 'device-1',
              checkInAt: any(named: 'checkInAt'),
            )).thenThrow(Exception('Network error'));
        return dutyBloc;
      },
      act: (bloc) => bloc.add(CheckInRequested(
        assignmentId: 'assignment-1',
        guardUserId: 'guard-1',
        deviceId: 'device-1',
      )),
      expect: () => [
        isA<DutyCheckInProgress>(),
        isA<DutyError>().having((s) => s.message, 'message', contains('Check-in gagal')),
      ],
    );

    blocTest<DutyBloc, DutyState>(
      'emits [DutyCheckOutProgress, DutyCompleted] on successful check-out',
      build: () {
        when(() => mockCheckOutUseCase(
              dutySessionId: 'duty-1',
              checkOutAt: any(named: 'checkOutAt'),
            )).thenAnswer((_) async => completedDutySession);
        return dutyBloc;
      },
      act: (bloc) => bloc.add(CheckOutRequested('duty-1')),
      expect: () => [
        isA<DutyCheckOutProgress>(),
        isA<DutyCompleted>().having((s) => s.dutySession.id, 'dutySession.id', 'duty-1'),
      ],
    );

    blocTest<DutyBloc, DutyState>(
      'emits DutyNotStarted when no active duty session',
      build: () {
        when(() => mockGetActiveDutySessionUseCase('guard-1'))
            .thenAnswer((_) async => null);
        return dutyBloc;
      },
      act: (bloc) => bloc.add(ActiveDutySessionLoaded('guard-1')),
      expect: () => [
        isA<DutyLoading>(),
        isA<DutyNotStarted>(),
      ],
    );

    blocTest<DutyBloc, DutyState>(
      'emits DutyActive when active duty session exists',
      build: () {
        when(() => mockGetActiveDutySessionUseCase('guard-1'))
            .thenAnswer((_) async => testDutySession);
        return dutyBloc;
      },
      act: (bloc) => bloc.add(ActiveDutySessionLoaded('guard-1')),
      expect: () => [
        isA<DutyLoading>(),
        isA<DutyActive>().having((s) => s.dutySession.id, 'dutySession.id', 'duty-1'),
      ],
    );

    blocTest<DutyBloc, DutyState>(
      'emits DutyCompleted when duty session is completed',
      build: () {
        when(() => mockGetActiveDutySessionUseCase('guard-1'))
            .thenAnswer((_) async => completedDutySession);
        return dutyBloc;
      },
      act: (bloc) => bloc.add(ActiveDutySessionLoaded('guard-1')),
      expect: () => [
        isA<DutyLoading>(),
        isA<DutyCompleted>().having((s) => s.dutySession.id, 'dutySession.id', 'duty-1'),
      ],
    );

    blocTest<DutyBloc, DutyState>(
      'emits SchedulesLoaded with today schedules when LoadSchedules runs',
      build: () {
        when(() => mockGetActiveDutySessionUseCase('guard-1'))
            .thenAnswer((_) async => null);
        when(() => mockGetTodaySchedulesUseCase('guard-1'))
            .thenAnswer((_) async => [testDutyAssignment]);
        return dutyBloc;
      },
      act: (bloc) => bloc.add(LoadSchedules('guard-1')),
      expect: () => [
        isA<DutyLoading>(),
        isA<SchedulesLoaded>()
            .having((s) => s.schedules.length, 'schedules.length', 1)
            .having((s) => s.schedules.first.routeName, 'routeName', 'Rute Utama')
            .having((s) => s.activeDutySession, 'activeDutySession', isNull),
      ],
    );

    blocTest<DutyBloc, DutyState>(
      'SchedulesLoaded carries the active duty session when one exists',
      build: () {
        when(() => mockGetActiveDutySessionUseCase('guard-1'))
            .thenAnswer((_) async => testDutySession);
        when(() => mockGetTodaySchedulesUseCase('guard-1'))
            .thenAnswer((_) async => [testDutyAssignment]);
        return dutyBloc;
      },
      act: (bloc) => bloc.add(LoadSchedules('guard-1')),
      expect: () => [
        isA<DutyLoading>(),
        isA<SchedulesLoaded>()
            .having((s) => s.activeDutySession?.id, 'activeDutySession.id', 'duty-1'),
      ],
    );
  });
}