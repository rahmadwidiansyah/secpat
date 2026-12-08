import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_session.dart';
import 'package:secpat_mobile/features/duty/domain/usecases/check_in_usecase.dart';
import 'package:secpat_mobile/features/duty/domain/usecases/check_out_usecase.dart';
import 'package:secpat_mobile/features/duty/domain/usecases/get_active_duty_session_usecase.dart';
import 'package:secpat_mobile/features/duty/domain/usecases/get_today_schedules_usecase.dart';
import 'package:secpat_mobile/features/duty/domain/usecases/watch_active_duty_session_usecase.dart';
import 'duty_event.dart';
import 'duty_state.dart';

class DutyBloc extends Bloc<DutyEvent, DutyState> {
  final CheckInUseCase _checkInUseCase;
  final CheckOutUseCase _checkOutUseCase;
  final GetActiveDutySessionUseCase _getActiveDutySessionUseCase;
  final WatchActiveDutySessionUseCase _watchActiveDutySessionUseCase;
  final GetTodaySchedulesUseCase _getTodaySchedulesUseCase;

  StreamSubscription<DutySession?>? _activeDutySubscription;

  DutyBloc({
    required CheckInUseCase checkInUseCase,
    required CheckOutUseCase checkOutUseCase,
    required GetActiveDutySessionUseCase getActiveDutySessionUseCase,
    required WatchActiveDutySessionUseCase watchActiveDutySessionUseCase,
    required GetTodaySchedulesUseCase getTodaySchedulesUseCase,
  })  : _checkInUseCase = checkInUseCase,
        _checkOutUseCase = checkOutUseCase,
        _getActiveDutySessionUseCase = getActiveDutySessionUseCase,
        _watchActiveDutySessionUseCase = watchActiveDutySessionUseCase,
        _getTodaySchedulesUseCase = getTodaySchedulesUseCase,
        super(const DutyInitial()) {
    on<CheckInRequested>(_onCheckInRequested);
    on<CheckOutRequested>(_onCheckOutRequested);
    on<ActiveDutySessionLoaded>(_onActiveDutySessionLoaded);
    on<ActiveDutySessionSubscriptionRequested>(
        _onActiveDutySessionSubscriptionRequested);
    on<LoadSchedules>(_onLoadSchedules);
  }

  Future<void> _onCheckInRequested(
    CheckInRequested event,
    Emitter<DutyState> emit,
  ) async {
    emit(const DutyCheckInProgress());
    try {
      final now = DateTime.now();
      final dutySession = await _checkInUseCase(
        assignmentId: event.assignmentId,
        guardUserId: event.guardUserId,
        deviceId: event.deviceId,
        checkInAt: now,
      );
      emit(DutyActive(dutySession));
    } catch (e) {
      emit(DutyError('Check-in gagal: $e'));
    }
  }

  Future<void> _onCheckOutRequested(
    CheckOutRequested event,
    Emitter<DutyState> emit,
  ) async {
    emit(const DutyCheckOutProgress());
    try {
      final now = DateTime.now();
      final dutySession = await _checkOutUseCase(
        dutySessionId: event.dutySessionId,
        checkOutAt: now,
      );
      emit(DutyCompleted(dutySession));
    } catch (e) {
      emit(DutyError('Check-out gagal: $e'));
    }
  }

  Future<void> _onActiveDutySessionLoaded(
    ActiveDutySessionLoaded event,
    Emitter<DutyState> emit,
  ) async {
    emit(const DutyLoading());
    try {
      final dutySession = await _getActiveDutySessionUseCase(event.guardUserId);
      if (dutySession == null) {
        emit(const DutyNotStarted());
      } else if (dutySession.status == 'completed') {
        emit(DutyCompleted(dutySession));
      } else {
        emit(DutyActive(dutySession));
      }
    } catch (e) {
      emit(DutyError('Gagal memuat sesi tugas: $e'));
    }
  }

  Future<void> _onActiveDutySessionSubscriptionRequested(
    ActiveDutySessionSubscriptionRequested event,
    Emitter<DutyState> emit,
  ) async {
    await _activeDutySubscription?.cancel();
    _activeDutySubscription = _watchActiveDutySessionUseCase(event.guardUserId).listen(
      (dutySession) {
        if (dutySession == null) {
          add(const ActiveDutySessionLoaded(''));
        } else if (dutySession.status == 'completed') {
          emit(DutyCompleted(dutySession));
        } else {
          emit(DutyActive(dutySession));
        }
      },
      onError: (e) {
        emit(DutyError('Error streaming duty session: $e'));
      },
    );
  }

  Future<void> _onLoadSchedules(
    LoadSchedules event,
    Emitter<DutyState> emit,
  ) async {
    emit(const DutyLoading());
    try {
      final activeSession =
          await _getActiveDutySessionUseCase(event.guardUserId);
      final schedules = await _getTodaySchedulesUseCase(event.guardUserId);

      emit(SchedulesLoaded(
        schedules: schedules,
        activeDutySession: activeSession?.status == 'active'
            ? activeSession
            : null,
      ));
    } catch (e) {
      emit(DutyError('Gagal memuat jadwal: $e'));
    }
  }

  @override
  Future<void> close() {
    _activeDutySubscription?.cancel();
    return super.close();
  }
}