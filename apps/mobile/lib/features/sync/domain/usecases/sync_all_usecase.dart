import '../repositories/sync_repository.dart';

class SyncAllUseCase {
  final SyncRepository _repository;

  SyncAllUseCase(this._repository);

  Future<SyncResult> call() async {
    return _repository.syncAll();
  }
}
