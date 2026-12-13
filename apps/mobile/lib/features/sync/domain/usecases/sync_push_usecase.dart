import '../repositories/sync_repository.dart';

class SyncPushUseCase {
  final SyncRepository _repository;

  SyncPushUseCase(this._repository);

  Future<SyncResult> call() => _repository.syncPush();
}
