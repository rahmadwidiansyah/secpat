import 'package:flutter_test/flutter_test.dart';

import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart';
import 'package:secpat_mobile/features/recap/domain/performance_recap.dart';

PatrolSession _session(String id, {DateTime? completedAt}) => PatrolSession(
      id: id,
      dutySessionId: 'd-$id',
      guardUserId: 'g1',
      assignmentId: 'a-$id',
      routeId: 'r1',
      routeVersionSnapshot: 1,
      runNumber: 1,
      sequenceModeSnapshot: 'fixed',
      status: completedAt == null ? 'active' : 'completed',
      completedAtDevice: completedAt,
      startedAtDevice: DateTime.utc(2026, 12, 1),
    );

void main() {
  test('rekap hanya menghitung 7 hari terakhir dan sesi selesai', () {
    final recap = buildRecap(
      sessions: [
        _session('s1', completedAt: DateTime.utc(2026, 12, 11)),
        _session('s2', completedAt: DateTime.utc(2026, 12, 1)),
        _session('s3'),
      ],
      eventsPerSession: const {'s1': 8, 's2': 5},
      now: DateTime.utc(2026, 12, 12),
    );

    expect(recap.roundsCompleted, 1);
    expect(recap.checkpointsScanned, 8);
    expect(recap.dailyCounts.length, 7);
    expect(recap.dailyCounts.reduce((a, b) => a + b), 1);
  });

  test('hari tanpa putaran tetap nol', () {
    final recap = buildRecap(
      sessions: const [],
      eventsPerSession: const {},
      now: DateTime.utc(2026, 12, 12),
    );

    expect(recap.roundsCompleted, 0);
    expect(recap.dailyCounts, everyElement(0));
  });
}
