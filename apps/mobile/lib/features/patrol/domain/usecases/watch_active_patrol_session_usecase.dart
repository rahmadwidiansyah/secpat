import '../entities/patrol_session.dart';
import '../repositories/patrol_repository.dart';

class WatchActivePatrolSessionUseCase {
  final PatrolRepository _repository;

  WatchActivePatrolSessionUseCase(this._repository);

  Stream<PatrolSession?> call(String guardUserId) {
    return _repository.watchActivePatrolSession(guardUserId);
  }
}