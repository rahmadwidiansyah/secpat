import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

class LocalFaceTemplateVault {
  LocalFaceTemplateVault({
    FlutterSecureStorage? secureStorage,
    Directory? supportDirectory,
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _supportDirectory = supportDirectory;

  static const _keyName = 'secpat_face_template_aes_key';
  static const _templateFileName = 'encrypted-template.json';

  final FlutterSecureStorage _secureStorage;
  final Directory? _supportDirectory;
  final AesGcm _cipher = AesGcm.with256bits();

  Future<void> saveTemplate({
    required List<double> embedding,
    required String modelVersion,
    required String thresholdProfile,
  }) async {
    if (embedding.isEmpty || embedding.any((value) => !value.isFinite)) {
      throw ArgumentError.value(embedding, 'embedding', 'Must contain finite values');
    }

    final key = await _loadOrCreateKey();
    final nonce = _cipher.newNonce();
    final encrypted = await _cipher.encrypt(
      utf8.encode(jsonEncode(embedding)),
      secretKey: key,
      nonce: nonce,
    );

    final file = await _templateFile();
    await file.parent.create(recursive: true);
    await file.writeAsString(jsonEncode({
      'version': 1,
      'model_version': modelVersion,
      'threshold_profile': thresholdProfile,
      'nonce': base64Encode(encrypted.nonce),
      'cipher_text': base64Encode(encrypted.cipherText),
      'mac': base64Encode(encrypted.mac.bytes),
    }));
  }

  Future<List<double>?> loadTemplate() async {
    final file = await _templateFile();
    if (!await file.exists()) return null;

    final envelope = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    final key = await _loadOrCreateKey();
    final secretBox = SecretBox(
      base64Decode(envelope['cipher_text'] as String),
      nonce: base64Decode(envelope['nonce'] as String),
      mac: Mac(base64Decode(envelope['mac'] as String)),
    );
    final clearText = await _cipher.decrypt(secretBox, secretKey: key);
    return (jsonDecode(utf8.decode(clearText)) as List)
        .map((value) => (value as num).toDouble())
        .toList(growable: false);
  }

  Future<void> deleteTemplate() async {
    final file = await _templateFile();
    if (await file.exists()) await file.delete();
    await _secureStorage.delete(key: _keyName);
  }

  Future<SecretKey> _loadOrCreateKey() async {
    final stored = await _secureStorage.read(key: _keyName);
    if (stored != null) {
      return SecretKey(base64Decode(stored));
    }

    final key = await _cipher.newSecretKey();
    await _secureStorage.write(
      key: _keyName,
      value: base64Encode(await key.extractBytes()),
    );
    return key;
  }

  Future<File> _templateFile() async {
    final directory = _supportDirectory ?? await getApplicationSupportDirectory();
    return File(path.join(directory.path, 'biometric', _templateFileName));
  }
}
