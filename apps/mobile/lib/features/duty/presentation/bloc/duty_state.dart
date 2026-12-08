import 'package:equatable/equatable.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_assignment.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_session.dart';

sealed class DutyState extends Equatable {
  const DutyState();

  @override
  List<Object?> get props => [];
}

class DutyInitial extends DutyState {
  const DutyInitial();
}

class DutyLoading extends DutyState {
  const DutyLoading();
}

class DutyCheckInProgress extends DutyState {
  const DutyCheckInProgress();
}

class DutyCheckOutProgress extends DutyState {
  const DutyCheckOutProgress();
}

class DutyActive extends DutyState {
  final DutySession dutySession;

  const DutyActive(this.dutySession);

  @override
  List<Object?> get props => [dutySession];
}

class DutyCompleted extends DutyState {
  final DutySession dutySession;

  const DutyCompleted(this.dutySession);

  @override
  List<Object?> get props => [dutySession];
}

class DutyError extends DutyState {
  final String message;

  const DutyError(this.message);

  @override
  List<Object?> get props => [message];
}

class DutyNotStarted extends DutyState {
  const DutyNotStarted();
}

class SchedulesLoaded extends DutyState {
  final List<DutyAssignment> schedules;
  final DutySession? activeDutySession;

  const SchedulesLoaded({
    required this.schedules,
    this.activeDutySession,
  });

  @override
  List<Object?> get props => [schedules, activeDutySession];
}