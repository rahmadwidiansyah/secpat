import '../entities/patrol_session.dart';
import '../repositories/patrol_repository.dart';

class StartPatrolUseCase {
  final PatrolRepository _repository;

  StartPatrolUseCase(this._repository);

  Future<PatrolSession> call({
    required String dutySessionId,
    required String guardUserId,
    required String assignmentId,
    required String routeId,
    required int routeVersion,
    required String sequenceMode,
  }) async {
    return _repository.startPatrolSession(
      dutySessionId: dutySessionId,
      guardUserId: guardUserId,
      assignmentId: assignmentId,
      routeId: routeId,
      routeVersion: routeVersion,
      sequenceMode: sequenceMode,
    );
  }
}