import 'package:equatable/equatable.dart';

/// A scheduled assignment for the signed-in guard, joined with its schedule,
/// route and shift so the duty home screen can render it without extra reads.
class DutyAssignment extends Equatable {
  final String assignmentId;
  final String scheduleId;
  final String guardUserId;
  final String routeId;
  final String routeName;
  final String shiftName;
  final String sequenceMode;
  final int routeVersion;
  final DateTime dutyDate;
  final DateTime startsAt;
  final DateTime endsAt;
  final DateTime windowStartAt;
  final DateTime windowEndAt;
  final int expectedPatrolCount;
  final String assignmentStatus;
  final String scheduleStatus;
  final int earlyStartMinutes;
  final int lateGraceMinutes;

  const DutyAssignment({
    required this.assignmentId,
    required this.scheduleId,
    required this.guardUserId,
    required this.routeId,
    required this.routeName,
    required this.shiftName,
    required this.sequenceMode,
    required this.routeVersion,
    required this.dutyDate,
    required this.startsAt,
    required this.endsAt,
    required this.windowStartAt,
    required this.windowEndAt,
    required this.expectedPatrolCount,
    required this.assignmentStatus,
    required this.scheduleStatus,
    required this.earlyStartMinutes,
    required this.lateGraceMinutes,
  });

  DateTime get checkInOpensAt =>
      windowStartAt.subtract(Duration(minutes: earlyStartMinutes));

  DateTime get checkInClosesAt =>
      windowEndAt.add(Duration(minutes: lateGraceMinutes));

  /// The server uses `assigned`/`accepted` (AssignmentStatus enum); older
  /// local rows may still store `active`.
  bool get isActive =>
      assignmentStatus == 'active' ||
      assignmentStatus == 'assigned' ||
      assignmentStatus == 'accepted';

  bool canCheckInAt(DateTime at) {
    final utc = at.toUtc();
    return !utc.isBefore(checkInOpensAt) && !utc.isAfter(checkInClosesAt);
  }

  @override
  List<Object?> get props => [
        assignmentId,
        scheduleId,
        guardUserId,
        routeId,
        routeName,
        shiftName,
        sequenceMode,
        routeVersion,
        dutyDate,
        startsAt,
        endsAt,
        windowStartAt,
        windowEndAt,
        expectedPatrolCount,
        assignmentStatus,
        scheduleStatus,
        earlyStartMinutes,
        lateGraceMinutes,
      ];
}
