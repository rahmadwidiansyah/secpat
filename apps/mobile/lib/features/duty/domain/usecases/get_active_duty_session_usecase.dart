import '../entities/duty_session.dart';
import '../repositories/duty_repository.dart';

class GetActiveDutySessionUseCase {
  final DutyRepository _repository;

  GetActiveDutySessionUseCase(this._repository);

  Future<DutySession?> call(String guardUserId) async {
    return _repository.getActiveDutySession(guardUserId);
  }
}