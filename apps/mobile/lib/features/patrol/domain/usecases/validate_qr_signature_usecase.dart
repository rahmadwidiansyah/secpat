import '../repositories/patrol_repository.dart';

class ValidateQrSignatureUseCase {
  final PatrolRepository _repository;

  ValidateQrSignatureUseCase(this._repository);

  Future<bool> call({
    required String checkpointId,
    required String payload,
    required String signature,
    required String publicKey,
  }) async {
    return _repository.validateQrSignature(
      checkpointId: checkpointId,
      payload: payload,
      signature: signature,
      publicKey: publicKey,
    );
  }
}