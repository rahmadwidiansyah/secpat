import '../entities/patrol_session.dart';
import '../repositories/patrol_repository.dart';

class GetActivePatrolSessionUseCase {
  final PatrolRepository _repository;

  GetActivePatrolSessionUseCase(this._repository);

  Future<PatrolSession?> call(String guardUserId) async {
    return _repository.getActivePatrolSession(guardUserId);
  }
}