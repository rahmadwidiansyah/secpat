import 'package:secpat_mobile/features/master_sync/domain/repositories/master_sync_repository.dart';

class SyncMasterDataUseCase {
  final MasterSyncRepository _repository;

  SyncMasterDataUseCase(this._repository);

  Future<void> call() => _repository.syncMasterData();
}
