import 'dart:io';

import 'package:flutter_secure_storage/test/test_flutter_secure_storage_platform.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/face_verification/data/datasources/local_face_template_vault.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('stores templates encrypted and removes the key when deleted', () async {
    final secureValues = <String, String>{};
    FlutterSecureStoragePlatform.instance =
        TestFlutterSecureStoragePlatform(secureValues);
    final supportDirectory = await Directory.systemTemp.createTemp('face-vault-');
    addTearDown(() => supportDirectory.delete(recursive: true));
    final vault = LocalFaceTemplateVault(supportDirectory: supportDirectory);

    await vault.saveTemplate(
      embedding: [0.125, -0.5, 0.875],
      modelVersion: 'model-v1',
      thresholdProfile: 'threshold-v1',
    );

    final storedFile = File(
      '${supportDirectory.path}/biometric/encrypted-template.json',
    );
    final encryptedEnvelope = await storedFile.readAsString();
    expect(await vault.loadTemplate(), [0.125, -0.5, 0.875]);
    expect(encryptedEnvelope, isNot(contains('0.125')));
    expect(secureValues, contains('secpat_face_template_aes_key'));

    await vault.deleteTemplate();

    expect(await storedFile.exists(), isFalse);
    expect(secureValues, isEmpty);
    expect(await vault.loadTemplate(), isNull);
  });

  test('rejects empty or non-finite embeddings', () async {
    final supportDirectory = await Directory.systemTemp.createTemp('face-vault-');
    addTearDown(() => supportDirectory.delete(recursive: true));
    final vault = LocalFaceTemplateVault(supportDirectory: supportDirectory);

    await expectLater(
      vault.saveTemplate(
        embedding: [],
        modelVersion: 'model-v1',
        thresholdProfile: 'threshold-v1',
      ),
      throwsArgumentError,
    );
    await expectLater(
      vault.saveTemplate(
        embedding: [double.nan],
        modelVersion: 'model-v1',
        thresholdProfile: 'threshold-v1',
      ),
      throwsArgumentError,
    );
  });
}
