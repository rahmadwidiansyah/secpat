import '../entities/patrol_event.dart';
import '../repositories/patrol_repository.dart';

class GetPatrolEventsUseCase {
  final PatrolRepository _repository;

  GetPatrolEventsUseCase(this._repository);

  Future<List<PatrolEvent>> call(String patrolSessionId) {
    return _repository.getPatrolEvents(patrolSessionId);
  }
}
