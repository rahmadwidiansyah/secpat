import '../entities/patrol_session.dart';
import '../repositories/patrol_repository.dart';

class CompletePatrolUseCase {
  final PatrolRepository _repository;

  CompletePatrolUseCase(this._repository);

  Future<PatrolSession> call(String patrolSessionId) async {
    return _repository.completePatrolSession(patrolSessionId);
  }
}