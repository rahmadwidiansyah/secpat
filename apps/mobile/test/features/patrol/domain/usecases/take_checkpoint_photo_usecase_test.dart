import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:secpat_mobile/features/patrol/domain/usecases/take_checkpoint_photo_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/take_selfie_usecase.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('secpat_photo_test');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('writes the photo into secpat/media and embeds GPS EXIF', () async {
    final source = img.Image(width: 8, height: 8);
    final bytes = Uint8List.fromList(img.encodeJpg(source, quality: 80));

    final useCase = TakeCheckpointPhotoUseCase(
      mediaDirectory: () async => tempDir,
    );
    final captured = await useCase(
      bytes: bytes,
      latitude: -6.2,
      longitude: 106.8,
      accuracy: 4.5,
      capturedAt: DateTime.utc(2026, 12, 7, 12),
    );

    final file = File(captured.path);
    expect(await file.exists(), isTrue);
    expect(p.dirname(captured.path), p.join(tempDir.path, 'secpat', 'media'));
    expect(p.extension(captured.path), '.jpg');
    expect(captured.sizeBytes, await file.length());
    expect(
      captured.sha256,
      sha256.convert(await file.readAsBytes()).toString(),
    );

    final decoded = img.decodeImage(await file.readAsBytes())!;
    final gps = decoded.exif.gpsIfd;
    expect(gps.gpsLatitude, closeTo(6.2, 0.0001));
    expect(gps.gpsLatitudeRef, 'S');
    expect(gps.gpsLongitude, closeTo(106.8, 0.0001));
    expect(gps.gpsLongitudeRef, 'E');
    expect(gps.gpsDate, isNotNull);
    expect(decoded.exif.exifIfd.userComment, contains('accuracy=4.5'));
  });

  test('writes selfies into secpat/selfies', () async {
    final source = img.Image(width: 8, height: 8);
    final bytes = Uint8List.fromList(img.encodeJpg(source, quality: 80));

    final useCase = TakeSelfieUseCase(
      mediaDirectory: () async => tempDir,
    );
    final captured = await useCase(
      bytes: bytes,
      latitude: -6.2,
      longitude: 106.8,
      capturedAt: DateTime.utc(2026, 12, 7, 12),
    );

    expect(p.dirname(captured.path), p.join(tempDir.path, 'secpat', 'selfies'));
  });
}
