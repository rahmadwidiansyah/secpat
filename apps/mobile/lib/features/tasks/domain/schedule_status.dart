import '../../duty/domain/entities/duty_assignment.dart';

enum ScheduleStatus { ready, upcoming, expired, done }

/// A schedule's status at [now]. Deliberately derived from the assignment's own
/// window so the UI can never enable a start outside it.
ScheduleStatus deriveScheduleStatus(
  DutyAssignment assignment,
  DateTime now, {
  bool targetReached = false,
}) {
  if (assignment.assignmentStatus == 'completed') {
    return ScheduleStatus.done;
  }
  if (now.isBefore(assignment.checkInOpensAt)) {
    return ScheduleStatus.upcoming;
  }
  if (now.isAfter(assignment.checkInClosesAt)) {
    return targetReached ? ScheduleStatus.done : ScheduleStatus.expired;
  }
  if (assignment.isActive && assignment.canCheckInAt(now)) {
    return targetReached ? ScheduleStatus.done : ScheduleStatus.ready;
  }
  return targetReached ? ScheduleStatus.done : ScheduleStatus.upcoming;
}

String scheduleStatusLabel(ScheduleStatus status) => switch (status) {
  ScheduleStatus.ready => 'Siap',
  ScheduleStatus.upcoming => 'Belum waktunya',
  ScheduleStatus.expired => 'Terlewat',
  ScheduleStatus.done => 'Selesai',
};
