import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/features/tasks/domain/route_round_progress.dart';

void main() {
  test('progres putaran duty B tidak mewarisi duty A pada rute yang sama', () async {
    final db = AppDatabase.forTesting();
    addTearDown(db.close);

    Future<void> seed(String id, String duty, String status) {
      return db.into(db.patrolSessions).insert(PatrolSessionsCompanion.insert(
            id: id,
            dutySessionId: duty,
            guardUserId: 'guard-1',
            assignmentId: 'assignment-1',
            routeId: 'route-1',
            routeVersionSnapshot: 1,
            sequenceModeSnapshot: 'fixed',
            status: status,
            startedAtDevice: Value(DateTime.utc(2026, 12, 18)),
          ));
    }

    await seed('a-1', 'duty-a', 'completed');
    await seed('b-1', 'duty-b', 'active');

    final sessions = await db.patrolSessionsDao
        .watchPatrolSessionsForDuty('duty-b')
        .first;
    final progress = <String, RouteRoundProgress>{};
    for (final session in sessions) {
      final key = RouteRoundProgress.key(session.assignmentId, session.routeId);
      progress[key] = (progress[key] ?? const RouteRoundProgress()).addSession(
        completed: session.status == 'completed',
        active: session.status == 'active',
      );
    }

    expect(sessions.map((session) => session.id), ['b-1']);
    expect(
      progress[RouteRoundProgress.key('assignment-1', 'route-1')]?.completedRounds,
      0,
    );
    expect(
      progress[RouteRoundProgress.key('assignment-1', 'route-1')]?.inProgress,
      true,
    );
  });
}
