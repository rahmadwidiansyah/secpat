import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class CapturedMedia {
  final String path;
  final String sha256;
  final int sizeBytes;

  const CapturedMedia({
    required this.path,
    required this.sha256,
    required this.sizeBytes,
  });
}

/// Persists a captured checkpoint photo in the app private storage and embeds
/// GPS metadata into the JPEG EXIF block.
class TakeCheckpointPhotoUseCase {
  final Future<Directory> Function() _mediaDirectory;
  final Uuid _uuid;

  TakeCheckpointPhotoUseCase({
    Future<Directory> Function()? mediaDirectory,
    Uuid? uuid,
  })  : _mediaDirectory = mediaDirectory ?? getApplicationDocumentsDirectory,
        _uuid = uuid ?? const Uuid();

  Future<CapturedMedia> call({
    required Uint8List bytes,
    required double latitude,
    required double longitude,
    double? accuracy,
    DateTime? capturedAt,
    String subdirectory = 'media',
  }) async {
    final timestamp = capturedAt ?? DateTime.now();
    final withExif = _embedExif(
      bytes: bytes,
      latitude: latitude,
      longitude: longitude,
      accuracy: accuracy,
      capturedAt: timestamp,
    );

    final root = await _mediaDirectory();
    final directory = Directory(p.join(root.path, 'secpat', subdirectory));
    await directory.create(recursive: true);

    final file = File(p.join(directory.path, '${_uuid.v7()}.jpg'));
    await file.writeAsBytes(withExif, flush: true);

    return CapturedMedia(
      path: file.path,
      sha256: sha256.convert(withExif).toString(),
      sizeBytes: withExif.length,
    );
  }

  Uint8List _embedExif({
    required Uint8List bytes,
    required double latitude,
    required double longitude,
    required DateTime capturedAt,
    double? accuracy,
  }) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return bytes;

    decoded.exif.gpsIfd.setGpsLocation(
      latitude: latitude,
      longitude: longitude,
    );
    decoded.exif.gpsIfd.gpsDate = capturedAt.toUtc().toIso8601String();
    decoded.exif.exifIfd.userComment = [
      'secpat',
      'captured_at=${capturedAt.toUtc().toIso8601String()}',
      if (accuracy != null) 'accuracy=$accuracy',
    ].join(';');

    return Uint8List.fromList(img.encodeJpg(decoded, quality: 80));
  }
}
