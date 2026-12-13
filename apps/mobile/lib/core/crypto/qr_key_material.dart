import 'dart:convert';

/// Converts the cached raw Ed25519 public key (hex) into the base64 form
/// expected by the QR signature verifier.
String? rawPublicKeyBase64(String? hex) {
  if (hex == null) return null;
  final cleaned = hex.replaceAll(RegExp('[^0-9a-fA-F]'), '');
  if (cleaned.length != 64) return null;
  final bytes = <int>[
    for (var i = 0; i < cleaned.length; i += 2)
      int.parse(cleaned.substring(i, i + 2), radix: 16),
  ];
  return base64Encode(bytes);
}
