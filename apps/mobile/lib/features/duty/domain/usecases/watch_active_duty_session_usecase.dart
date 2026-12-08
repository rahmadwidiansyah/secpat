import '../entities/duty_session.dart';
import '../repositories/duty_repository.dart';

class WatchActiveDutySessionUseCase {
  final DutyRepository _repository;

  WatchActiveDutySessionUseCase(this._repository);

  Stream<DutySession?> call(String guardUserId) {
    return _repository.watchActiveDutySession(guardUserId);
  }
}