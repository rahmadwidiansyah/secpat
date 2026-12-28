import 'package:flutter_test/flutter_test.dart';

import 'package:secpat_mobile/features/tasks/domain/task_history.dart';

void main() {
  final now = DateTime.utc(2026, 12, 21, 12);
  final entry = ScheduleTaskEntry(
    assignmentId: 'a-1',
    routeName: 'Rute 1',
    shiftName: 'Pagi',
    windowStartAt: DateTime.utc(2026, 12, 21, 6),
    windowEndAt: DateTime.utc(2026, 12, 21, 10),
    status: 'assigned',
    expectedRounds: 2,
    completedRounds: 0,
  );

  ScheduleTaskEntry withCompleted(int completed) => ScheduleTaskEntry(
        assignmentId: entry.assignmentId,
        routeName: entry.routeName,
        shiftName: entry.shiftName,
        windowStartAt: entry.windowStartAt,
        windowEndAt: entry.windowEndAt,
        status: entry.status,
        expectedRounds: entry.expectedRounds,
        completedRounds: completed,
      );

  test('jadwal lewat tanpa putaran berlabel Tidak dikerjakan', () {
    expect(scheduleTaskStatusLabel(entry, now), 'Tidak dikerjakan');
  });

  test('jadwal lewat dengan sebagian putaran tetap berlabel Terlewat', () {
    expect(scheduleTaskStatusLabel(withCompleted(1), now), 'Terlewat');
  });

  test('jadwal yang masih berjalan berlabel Aktif', () {
    expect(
      scheduleTaskStatusLabel(entry, DateTime.utc(2026, 12, 21, 8)),
      'Aktif',
    );
  });

  test('jadwal lewat yang memenuhi target berlabel Selesai', () {
    expect(scheduleTaskStatusLabel(withCompleted(2), now), 'Selesai');
  });

  test('jadwal dibatalkan tetap berlabel Dibatalkan walau target tercapai', () {
    final cancelled = ScheduleTaskEntry(
      assignmentId: entry.assignmentId,
      routeName: entry.routeName,
      shiftName: entry.shiftName,
      windowStartAt: entry.windowStartAt,
      windowEndAt: entry.windowEndAt,
      status: 'cancelled',
      expectedRounds: entry.expectedRounds,
      completedRounds: 2,
    );
    expect(scheduleTaskStatusLabel(cancelled, now), 'Dibatalkan');
  });
}
