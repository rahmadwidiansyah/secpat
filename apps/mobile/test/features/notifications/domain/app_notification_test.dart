import 'package:flutter_test/flutter_test.dart';

import 'package:secpat_mobile/features/duty/domain/entities/duty_assignment.dart';
import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';
import 'package:secpat_mobile/features/notifications/domain/app_notification.dart';

Incident _incident(String id, {String status = 'submitted', String? priorityId}) =>
    Incident(
      id: id,
      title: 'Insiden $id',
      description: 'D',
      status: status,
      priorityId: priorityId,
      reporterUserId: 'g1',
      idempotencyKey: 'i-$id',
    );

DutyAssignment _assignment(String id, {required DateTime starts, required DateTime ends}) =>
    DutyAssignment(
      assignmentId: id,
      scheduleId: 's-$id',
      guardUserId: 'g1',
      routeId: 'r1',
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
      assignmentStatus: 'assigned',
      scheduleStatus: 'active',
      earlyStartMinutes: 30,
      lateGraceMinutes: 15,
    );

void main() {
  test('notifikasi diturunkan dari insiden darurat dan jadwal siap', () {
    final now = DateTime.utc(2026, 12, 12, 9);
    final items = deriveNotifications(
      urgentIncidents: [_incident('i1', priorityId: 'u')],
      schedules: [
        _assignment(
          'assignment-1',
          starts: now.subtract(const Duration(hours: 1)),
          ends: now.add(const Duration(hours: 4)),
        ),
        _assignment(
          'assignment-2',
          starts: now.subtract(const Duration(hours: 8)),
          ends: now.subtract(const Duration(hours: 4)),
        ),
      ],
      readIds: const {},
      now: now,
    );

    expect(
      items.map((e) => e.id),
      containsAll(['incident:i1', 'schedule:assignment-1']),
    );
    expect(items.any((e) => e.id == 'schedule:assignment-2'), isFalse);
    expect(items.every((e) => !e.isRead), isTrue);
  });

  test('yang sudah dibaca ditandai', () {
    final now = DateTime.utc(2026, 12, 12, 9);
    final items = deriveNotifications(
      urgentIncidents: [_incident('i1')],
      schedules: const [],
      readIds: const {'incident:i1'},
      now: now,
    );

    expect(items.single.isRead, isTrue);
  });
}
