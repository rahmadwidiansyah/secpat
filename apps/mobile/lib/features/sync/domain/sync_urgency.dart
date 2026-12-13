import '../../duty/presentation/bloc/duty_state.dart';
import '../../patrol/presentation/bloc/patrol_state.dart';

enum SyncUrgency { immediate, debounced }

/// High-frequency checkpoint/checklist emissions are coalesced; duty and
/// completion transitions are worth an immediate request.
const Duration syncBatchDebounce = Duration(milliseconds: 1500);

SyncUrgency urgencyForDutyState(DutyState state) {
  if (state is DutyActive || state is DutyCompleted) {
    return SyncUrgency.immediate;
  }
  return SyncUrgency.debounced;
}

SyncUrgency urgencyForPatrolState(PatrolState state, {PatrolState? previous}) {
  // PatrolActive is re-emitted after every recorded checkpoint, so only the
  // transition INTO it (from a non-active state) means "patrol started".
  if (state is PatrolActive && previous is! PatrolActive) {
    return SyncUrgency.immediate;
  }
  if (state is PatrolCompleted) return SyncUrgency.immediate;
  return SyncUrgency.debounced;
}
