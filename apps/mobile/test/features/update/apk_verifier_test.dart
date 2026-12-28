import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/update/data/apk_verifier.dart';
import 'package:secpat_mobile/features/update/data/update_platform.dart';
import 'package:secpat_mobile/features/update/domain/app_version_info.dart';

import 'update_test_support.dart';

class _FakePlatform implements UpdatePlatform {
  _FakePlatform(this.inspection);

  UpdateInspection inspection;
  Object? inspectError;

  @override
  Future<AppVersionInfo> getCurrentVersion() async =>
      const AppVersionInfo(versionName: '0.2.2', versionCode: 2002);

  @override
  Future<UpdateInspection> inspectApk(String path) async {
    final error = inspectError;
    if (error != null) throw error;
    return inspection;
  }

  @override
  Future<bool> canRequestPackageInstalls() async => true;

  @override
  Future<void> openInstallPermissionSettings() async {}

  @override
  Future<bool> installApk(String path) async => true;

  @override
  Future<DeviceModelInfo> getDeviceModel() async => const DeviceModelInfo(manufacturer: 'Test', model: 'Device');
}

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('secpat-verifier-test-');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  UpdateInspection validInspection() => const UpdateInspection(
    packageName: 'com.tvri.security',
    versionCode: 2003,
    versionName: '0.2.3',
    signers: [
      'fab8f65ae37b16d23506d34e897baddde1d03ae43f51283026189caa08264168',
    ],
  );

  Future<File> writeApk(List<int> bytes) async {
    final file = File('${tempDir.path}/tvri-security-2003.apk');
    await file.writeAsBytes(bytes);
    return file;
  }

  test(
    'accepts matching size, SHA-256, package, version, and signer',
    () async {
      final bytes = List<int>.generate(4096, (i) => i % 253);
      final file = await writeApk(bytes);
      final platform = _FakePlatform(validInspection());
      final verifier = ApkVerifier(platform: platform);
      final info = testUpdateInfo(
        fileSize: bytes.length,
        sha256: sha256.convert(bytes).toString(),
      );

      await verifier.verify(path: file.path, info: info);

      expect(await file.exists(), isTrue);
    },
  );

  test('deletes APK when size does not match manifest', () async {
    final bytes = List<int>.filled(100, 1);
    final file = await writeApk(bytes);
    final verifier = ApkVerifier(platform: _FakePlatform(validInspection()));
    final info = testUpdateInfo(
      fileSize: bytes.length + 1,
      sha256: sha256.convert(bytes).toString(),
    );

    await expectLater(
      verifier.verify(path: file.path, info: info),
      throwsA(
        isA<ApkVerificationException>().having(
          (error) => error.message,
          'message',
          contains('Ukuran'),
        ),
      ),
    );
    expect(await file.exists(), isFalse);
  });

  test('deletes APK when SHA-256 does not match manifest', () async {
    final bytes = List<int>.filled(100, 1);
    final file = await writeApk(bytes);
    final verifier = ApkVerifier(platform: _FakePlatform(validInspection()));
    final info = testUpdateInfo(fileSize: bytes.length, sha256: 'c' * 64);

    await expectLater(
      verifier.verify(path: file.path, info: info),
      throwsA(isA<ApkVerificationException>()),
    );
    expect(await file.exists(), isFalse);
  });

  test('deletes APK when native inspection fails', () async {
    final bytes = List<int>.filled(100, 1);
    final file = await writeApk(bytes);
    final platform = _FakePlatform(validInspection())
      ..inspectError = Exception('broken apk');
    final verifier = ApkVerifier(platform: platform);
    final info = testUpdateInfo(
      fileSize: bytes.length,
      sha256: sha256.convert(bytes).toString(),
    );

    await expectLater(
      verifier.verify(path: file.path, info: info),
      throwsA(isA<ApkVerificationException>()),
    );
    expect(await file.exists(), isFalse);
  });

  test(
    'rejects wrong package, versionCode, versionName, and signers',
    () async {
      final bytes = List<int>.filled(100, 1);
      final info = testUpdateInfo(
        fileSize: bytes.length,
        sha256: sha256.convert(bytes).toString(),
      );
      final wrongInspections = <UpdateInspection>[
        const UpdateInspection(
          packageName: 'com.example.fake',
          versionCode: 2003,
          versionName: '0.2.3',
          signers: [
            'fab8f65ae37b16d23506d34e897baddde1d03ae43f51283026189caa08264168',
          ],
        ),
        const UpdateInspection(
          packageName: 'com.tvri.security',
          versionCode: 2004,
          versionName: '0.2.3',
          signers: [
            'fab8f65ae37b16d23506d34e897baddde1d03ae43f51283026189caa08264168',
          ],
        ),
        const UpdateInspection(
          packageName: 'com.tvri.security',
          versionCode: 2003,
          versionName: '0.2.4',
          signers: [
            'fab8f65ae37b16d23506d34e897baddde1d03ae43f51283026189caa08264168',
          ],
        ),
        const UpdateInspection(
          packageName: 'com.tvri.security',
          versionCode: 2003,
          versionName: '0.2.3',
          signers: [
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
          ],
        ),
        const UpdateInspection(
          packageName: 'com.tvri.security',
          versionCode: 2003,
          versionName: '0.2.3',
          signers: [
            'fab8f65ae37b16d23506d34e897baddde1d03ae43f51283026189caa08264168',
            'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
          ],
        ),
      ];

      for (final inspection in wrongInspections) {
        final file = await writeApk(bytes);
        final verifier = ApkVerifier(platform: _FakePlatform(inspection));
        await expectLater(
          verifier.verify(path: file.path, info: info),
          throwsA(isA<ApkVerificationException>()),
        );
        expect(await file.exists(), isFalse);
      }
    },
  );

  test('rejects missing APK file', () async {
    final verifier = ApkVerifier(platform: _FakePlatform(validInspection()));
    final info = testUpdateInfo();

    await expectLater(
      verifier.verify(path: '${tempDir.path}/missing.apk', info: info),
      throwsA(isA<ApkVerificationException>()),
    );
  });
}
