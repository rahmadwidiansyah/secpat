import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_session.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_state.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_state.dart';
import 'package:secpat_mobile/features/sync/domain/sync_urgency.dart';

DutySession _duty() => const DutySession(
      id: 'duty-1',
      assignmentId: 'assignment-1',
      guardUserId: 'guard-1',
      deviceId: 'device-1',
      status: 'active',
    );

PatrolSession _patrol() => const PatrolSession(
      id: 'patrol-1',
      dutySessionId: 'duty-1',
      guardUserId: 'guard-1',
      assignmentId: 'assignment-1',
      routeId: 'route-1',
      routeVersionSnapshot: 1,
      runNumber: 1,
      sequenceModeSnapshot: 'fixed',
      status: 'active',
    );

void main() {
  test('check-in/check-out langsung dikirim', () {
    expect(urgencyForDutyState(DutyActive(_duty())), SyncUrgency.immediate);
    expect(urgencyForDutyState(DutyCompleted(_duty())), SyncUrgency.immediate);
  });

  test('muat daftar jadwal tetap di-debounce', () {
    expect(urgencyForDutyState(const DutyInitial()), SyncUrgency.debounced);
    expect(
      urgencyForDutyState(const SchedulesLoaded(schedules: [])),
      SyncUrgency.debounced,
    );
  });

  test('selesai patroli langsung dikirim', () {
    expect(
      urgencyForPatrolState(PatrolCompleted(_patrol())),
      SyncUrgency.immediate,
    );
  });

  test('transisi masuk PatrolActive = mulai patroli, langsung dikirim', () {
    expect(
      urgencyForPatrolState(
        PatrolActive(
          patrolSession: _patrol(),
          routeCheckpoints: const [],
          completedEvents: const [],
        ),
        previous: const PatrolNotStarted(),
      ),
      SyncUrgency.immediate,
    );
  });

  test('PatrolActive berulang (scan checkpoint) tetap di-debounce', () {
    expect(
      urgencyForPatrolState(
        PatrolActive(
          patrolSession: _patrol(),
          routeCheckpoints: const [],
          completedEvents: const [],
        ),
        previous: PatrolActive(
          patrolSession: _patrol(),
          routeCheckpoints: const [],
          completedEvents: const [],
        ),
      ),
      SyncUrgency.debounced,
    );
  });

  test('error dan state lain tetap di-debounce', () {
    expect(
      urgencyForPatrolState(const PatrolError('x')),
      SyncUrgency.debounced,
    );
  });
}
