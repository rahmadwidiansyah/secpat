import 'dart:io';

import 'package:crypto/crypto.dart';

/// SHA-256 certificate pinning for the API host.
///
/// A pin is the lowercase hex SHA-256 of the certificate DER bytes, supplied at
/// build time:
///   flutter build apk --dart-define=API_CERT_SHA256=ab12...,cd34...
///
/// The pin is enforced when the platform rejects a certificate. That blocks
/// self-signed or untrusted-CA interception; it is not a substitute for full
/// SPKI pinning of an otherwise trusted certificate.
class CertificatePin {
  final Set<String> allowedSha256;

  const CertificatePin(this.allowedSha256);

  static CertificatePin? fromEnvironment() {
    const raw = String.fromEnvironment('API_CERT_SHA256');
    if (raw.isEmpty) return null;

    final pins = raw.split(',').map(normalize).where((pin) => pin.isNotEmpty).toSet();

    return pins.isEmpty ? null : CertificatePin(pins);
  }

  static String normalize(String fingerprint) =>
      fingerprint.toLowerCase().replaceAll(':', '').replaceAll(' ', '').trim();

  bool matchesDer(List<int> der) => allowedSha256.contains(sha256.convert(der).toString());

  bool matches(X509Certificate certificate) => matchesDer(certificate.der);
}
