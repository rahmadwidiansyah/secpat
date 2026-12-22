import '../entities/patrol_finding.dart';
import '../repositories/patrol_repository.dart';

class GetPatrolFindingsUseCase {
  final PatrolRepository _repository;

  GetPatrolFindingsUseCase(this._repository);

  Future<List<PatrolFinding>> call(String patrolSessionId) {
    return _repository.getFindings(patrolSessionId);
  }
}
