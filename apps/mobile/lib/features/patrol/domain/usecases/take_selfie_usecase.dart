import 'dart:io';
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import 'take_checkpoint_photo_usecase.dart';

/// Persists a selfie in the app private storage, reusing the checkpoint photo
/// pipeline (GPS EXIF, SHA-256, size) with a `selfies` subdirectory.
class TakeSelfieUseCase {
  final TakeCheckpointPhotoUseCase _photoUseCase;

  TakeSelfieUseCase({
    Future<Directory> Function()? mediaDirectory,
    Uuid? uuid,
  }) : _photoUseCase = TakeCheckpointPhotoUseCase(
          mediaDirectory: mediaDirectory,
          uuid: uuid,
        );

  Future<CapturedMedia> call({
    required Uint8List bytes,
    required double latitude,
    required double longitude,
    double? accuracy,
    DateTime? capturedAt,
  }) {
    return _photoUseCase(
      bytes: bytes,
      latitude: latitude,
      longitude: longitude,
      accuracy: accuracy,
      capturedAt: capturedAt,
      subdirectory: 'selfies',
    );
  }
}
