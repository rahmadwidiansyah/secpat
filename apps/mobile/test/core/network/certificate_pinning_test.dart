import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/network/certificate_pinning.dart';

void main() {
  test('normalizes colon and space separated fingerprints', () {
    expect(CertificatePin.normalize('AA:BB:CC'), 'aabbcc');
    expect(CertificatePin.normalize(' aa bb '), 'aabb');
  });

  test('matches a certificate DER digest against the allowed pins', () {
    final der = utf8.encode('secpat-certificate');
    final pin = CertificatePin({sha256.convert(der).toString()});

    expect(pin.matchesDer(der), isTrue);
    expect(pin.matchesDer(utf8.encode('other-certificate')), isFalse);
  });

  test('has no pin when the build define is absent', () {
    expect(CertificatePin.fromEnvironment(), isNull);
  });
}
