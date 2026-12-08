import '../entities/offline_ticket.dart';
import '../repositories/auth_repository.dart';

class GetOfflineTicketUseCase {
  final AuthRepository _repository;

  GetOfflineTicketUseCase(this._repository);

  Future<OfflineTicketResult> call() async {
    return _repository.getOfflineTicket();
  }
}