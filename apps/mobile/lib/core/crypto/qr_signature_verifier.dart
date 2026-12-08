import 'dart:convert';

import 'package:cryptography/cryptography.dart';

/// Verifies Ed25519 signatures used by checkpoint QR codes.
///
/// The signature is expected to be base64 encoded and the public key is the
/// raw 32 byte Ed25519 public key, also base64 encoded.
class QrSignatureVerifier {
  final Ed25519 _algorithm;

  QrSignatureVerifier({Ed25519? algorithm})
      : _algorithm = algorithm ?? Ed25519();

  /// Verifies [signature] over the UTF-8 bytes of [payload].
  ///
  /// Returns `false` for any malformed input instead of throwing so callers can
  /// treat verification failures as an invalid scan.
  Future<bool> verify({
    required String payload,
    required String signature,
    required String publicKey,
  }) async {
    try {
      final publicKeyObject = SimplePublicKey(
        base64.decode(publicKey),
        type: KeyPairType.ed25519,
      );
      final signatureObject = Signature(
        base64.decode(signature),
        publicKey: publicKeyObject,
      );

      return await _algorithm.verify(
        utf8.encode(payload),
        signature: signatureObject,
      );
    } catch (_) {
      return false;
    }
  }

  /// Verifies a signature over the canonical JSON representation of [payload].
  Future<bool> verifyCanonicalJson({
    required Map<String, dynamic> payload,
    required String signature,
    required String publicKey,
  }) {
    return verify(
      payload: canonicalize(payload),
      signature: signature,
      publicKey: publicKey,
    );
  }

  /// Produces deterministic JSON with recursively sorted keys and no
  /// insignificant whitespace.
  static String canonicalize(Map<String, dynamic> payload) {
    return jsonEncode(_canonicalValue(payload));
  }

  static dynamic _canonicalValue(dynamic value) {
    if (value is Map) {
      final keys = value.keys.map((key) => key.toString()).toList()..sort();
      return <String, dynamic>{
        for (final key in keys) key: _canonicalValue(value[key]),
      };
    }
    if (value is List) {
      return value.map(_canonicalValue).toList();
    }
    return value;
  }
}
