import '../entities/duty_session.dart';
import '../repositories/duty_repository.dart';

class CheckOutUseCase {
  final DutyRepository _repository;

  CheckOutUseCase(this._repository);

  Future<DutySession> call({
    required String dutySessionId,
    required DateTime checkOutAt,
  }) async {
    return _repository.checkOut(
      dutySessionId: dutySessionId,
      checkOutAt: checkOutAt,
    );
  }
}