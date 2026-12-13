import '../repositories/sync_repository.dart';

class SyncPullUseCase {
  final SyncRepository _repository;

  SyncPullUseCase(this._repository);

  Future<SyncResult> call() => _repository.syncPull();
}
