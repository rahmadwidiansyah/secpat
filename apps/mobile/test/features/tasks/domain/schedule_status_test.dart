import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_assignment.dart';
import 'package:secpat_mobile/features/tasks/domain/schedule_status.dart';

DutyAssignment _assignment({
  required DateTime starts,
  required DateTime ends,
  int early = 30,
  int grace = 15,
  String assignmentStatus = 'assigned',
}) =>
    DutyAssignment(
      assignmentId: 'assignment-1',
      scheduleId: 'schedule-1',
      guardUserId: 'guard-1',
      routeId: 'route-1',
      routeName: 'Rute Utama',
      shiftName: 'Pagi',
      sequenceMode: 'fixed',
      routeVersion: 1,
      dutyDate: DateTime.utc(starts.year, starts.month, starts.day),
      startsAt: starts,
      endsAt: ends,
      windowStartAt: starts,
      windowEndAt: ends,
      expectedPatrolCount: 2,
      assignmentStatus: assignmentStatus,
      scheduleStatus: 'active',
      earlyStartMinutes: early,
      lateGraceMinutes: grace,
    );

void main() {
  final starts = DateTime.utc(2026, 12, 12, 8);
  final ends = DateTime.utc(2026, 12, 12, 16);

  test('siap di dalam jendela check-in', () {
    expect(
      deriveScheduleStatus(_assignment(starts: starts, ends: ends),
          DateTime.utc(2026, 12, 12, 9)),
      ScheduleStatus.ready,
    );
  });

  test('belum waktunya sebelum jendela buka', () {
    expect(
      deriveScheduleStatus(_assignment(starts: starts, ends: ends),
          DateTime.utc(2026, 12, 12, 7)),
      ScheduleStatus.upcoming,
    );
  });

  test('terlewat setelah jendela tutup', () {
    expect(
      deriveScheduleStatus(_assignment(starts: starts, ends: ends),
          DateTime.utc(2026, 12, 12, 17)),
      ScheduleStatus.expired,
    );
  });

  test('selesai saat assignmentStatus completed', () {
    expect(
      deriveScheduleStatus(
        _assignment(
          starts: starts,
          ends: ends,
          assignmentStatus: 'completed',
        ),
        DateTime.utc(2026, 12, 12, 9),
      ),
      ScheduleStatus.done,
    );
  });

  test('label status berbahasa Indonesia', () {
    expect(scheduleStatusLabel(ScheduleStatus.ready), 'Siap');
    expect(scheduleStatusLabel(ScheduleStatus.expired), 'Terlewat');
  });

  test('target tercapai tetap selesai walau jendela sudah lewat', () {
    expect(
      deriveScheduleStatus(
        _assignment(starts: starts, ends: ends),
        DateTime.utc(2026, 12, 12, 17),
        targetReached: true,
      ),
      ScheduleStatus.done,
    );
  });

  test('target tercapai selesai saat jendela masih aktif', () {
    expect(
      deriveScheduleStatus(
        _assignment(starts: starts, ends: ends),
        DateTime.utc(2026, 12, 12, 9),
        targetReached: true,
      ),
      ScheduleStatus.done,
    );
  });
}
