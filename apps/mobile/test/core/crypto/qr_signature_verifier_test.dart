import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/crypto/qr_signature_verifier.dart';

void main() {
  final algorithm = Ed25519();
  late KeyPair keyPair;
  late String publicKeyBase64;

  setUp(() async {
    keyPair = await algorithm.newKeyPair();
    final publicKey = (await keyPair.extractPublicKey()) as SimplePublicKey;
    publicKeyBase64 = base64.encode(publicKey.bytes);
  });

  Future<String> sign(String message) async {
    final signature = await algorithm.sign(
      utf8.encode(message),
      keyPair: keyPair,
    );
    return base64.encode(signature.bytes);
  }

  group('QrSignatureVerifier', () {
    const payload =
        '{"checkpoint_id":"cp-1","issued_at":"2026-12-07T00:00:00Z","public_key_id":"key-1","version":1}';

    test('accepts a valid Ed25519 signature', () async {
      final verifier = QrSignatureVerifier();
      final signature = await sign(payload);

      final result = await verifier.verify(
        payload: payload,
        signature: signature,
        publicKey: publicKeyBase64,
      );

      expect(result, isTrue);
    });

    test('rejects a tampered payload', () async {
      final verifier = QrSignatureVerifier();
      final signature = await sign(payload);
      const tampered = '{"checkpoint_id":"cp-2","issued_at":"2026-12-07T00:00:00Z","public_key_id":"key-1","version":1}';

      final result = await verifier.verify(
        payload: tampered,
        signature: signature,
        publicKey: publicKeyBase64,
      );

      expect(result, isFalse);
    });

    test('rejects a signature produced by another key', () async {
      final verifier = QrSignatureVerifier();
      final otherKeyPair = await algorithm.newKeyPair();
      final otherSignature = await algorithm.sign(
        utf8.encode(payload),
        keyPair: otherKeyPair,
      );

      final result = await verifier.verify(
        payload: payload,
        signature: base64.encode(otherSignature.bytes),
        publicKey: publicKeyBase64,
      );

      expect(result, isFalse);
    });

    test('rejects malformed base64 instead of throwing', () async {
      final verifier = QrSignatureVerifier();

      final result = await verifier.verify(
        payload: payload,
        signature: 'not-base64!!',
        publicKey: publicKeyBase64,
      );

      expect(result, isFalse);
    });

    test('rejects malformed public key instead of throwing', () async {
      final verifier = QrSignatureVerifier();
      final signature = await sign(payload);

      final result = await verifier.verify(
        payload: payload,
        signature: signature,
        publicKey: 'also-not-base64!!',
      );

      expect(result, isFalse);
    });

    test('canonicalize sorts keys recursively and removes whitespace', () {
      final canonical = QrSignatureVerifier.canonicalize({
        'version': 1,
        'checkpoint_id': 'cp-1',
        'nested': {'b': 2, 'a': 1},
      });

      expect(
        canonical,
        '{"checkpoint_id":"cp-1","nested":{"a":1,"b":2},"version":1}',
      );
    });

    test('verifyCanonicalJson matches a signature over canonical JSON',
        () async {
      final verifier = QrSignatureVerifier();
      final message = QrSignatureVerifier.canonicalize({
        'version': 1,
        'checkpoint_id': 'cp-1',
        'issued_at': '2026-12-07T00:00:00Z',
        'public_key_id': 'key-1',
      });
      final signature = await sign(message);

      final result = await verifier.verifyCanonicalJson(
        payload: {
          'issued_at': '2026-12-07T00:00:00Z',
          'public_key_id': 'key-1',
          'version': 1,
          'checkpoint_id': 'cp-1',
        },
        signature: signature,
        publicKey: publicKeyBase64,
      );

      expect(result, isTrue);
    });
  });
}
