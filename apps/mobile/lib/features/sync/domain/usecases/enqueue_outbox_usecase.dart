import 'package:uuid/uuid.dart';

import '../repositories/sync_repository.dart';

class EnqueueOutboxUseCase {
  final SyncRepository _repository;
  final Uuid _uuid;

  EnqueueOutboxUseCase(this._repository, [Uuid uuid = const Uuid()])
      : _uuid = uuid;

  Future<void> call(String eventType, Map<String, dynamic> payload) async {
    return _repository.enqueue(eventType, payload, _uuid.v7());
  }
}
