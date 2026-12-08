import '../entities/duty_assignment.dart';
import '../repositories/duty_repository.dart';

class GetTodaySchedulesUseCase {
  final DutyRepository _repository;

  GetTodaySchedulesUseCase(this._repository);

  Future<List<DutyAssignment>> call(String guardUserId) {
    return _repository.getTodaySchedules(guardUserId);
  }
}
