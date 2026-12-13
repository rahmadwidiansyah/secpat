import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/crypto/qr_key_material.dart';

void main() {
  group('rawPublicKeyBase64', () {
    test('converts the cached hex key to base64', () {
      expect(
        rawPublicKeyBase64('000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f'),
        'AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=',
      );
    });

    test('accepts uppercase hex with separators', () {
      expect(
        rawPublicKeyBase64('00:11:22:33:44:55:66:77:88:99:AA:BB:CC:DD:EE:FF:'
            '00:11:22:33:44:55:66:77:88:99:AA:BB:CC:DD:EE:FF'),
        isNotNull,
      );
    });

    test('returns null for missing or malformed keys', () {
      expect(rawPublicKeyBase64(null), isNull);
      expect(rawPublicKeyBase64(''), isNull);
      expect(rawPublicKeyBase64('abcd'), isNull);
    });
  });
}
