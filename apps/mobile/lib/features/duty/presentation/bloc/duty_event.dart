import 'package:equatable/equatable.dart';

sealed class DutyEvent extends Equatable {
  const DutyEvent();

  @override
  List<Object?> get props => [];
}

class CheckInRequested extends DutyEvent {
  final String assignmentId;
  final String guardUserId;
  final String deviceId;

  const CheckInRequested({
    required this.assignmentId,
    required this.guardUserId,
    required this.deviceId,
  });

  @override
  List<Object?> get props => [assignmentId, guardUserId, deviceId];
}

class CheckOutRequested extends DutyEvent {
  final String dutySessionId;

  const CheckOutRequested(this.dutySessionId);

  @override
  List<Object?> get props => [dutySessionId];
}

class ActiveDutySessionLoaded extends DutyEvent {
  final String guardUserId;

  const ActiveDutySessionLoaded(this.guardUserId);

  @override
  List<Object?> get props => [guardUserId];
}

class ActiveDutySessionSubscriptionRequested extends DutyEvent {
  final String guardUserId;

  const ActiveDutySessionSubscriptionRequested(this.guardUserId);

  @override
  List<Object?> get props => [guardUserId];
}

class LoadSchedules extends DutyEvent {
  final String guardUserId;

  const LoadSchedules(this.guardUserId);

  @override
  List<Object?> get props => [guardUserId];
}