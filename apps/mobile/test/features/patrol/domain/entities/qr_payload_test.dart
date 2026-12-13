import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/qr_payload.dart';

void main() {
  group('QrPayload', () {
    test('parses the server v2 payload and canonicalizes every signed field', () {
      final raw = jsonEncode({
        'v': 2,
        'site_id': 'BLD-A',
        'checkpoint_id': 'cp-1',
        'checkpoint_code': 'CP-1',
        'key_id': 'test-key',
        'not_after': '2026-12-11T12:00:00Z',
        'signature': 'c2ln',
      });

      final payload = QrPayload.tryParse(raw);

      expect(payload, isNotNull);
      expect(payload!.isV2, isTrue);
      expect(payload.isLegacyPipe, isFalse);
      expect(payload.checkpointId, 'cp-1');
      expect(payload.checkpointCode, 'CP-1');
      expect(payload.publicKeyId, 'test-key');
      expect(payload.notAfter, DateTime.utc(2026, 12, 11, 12));
      expect(
        payload.signingString,
        '{"checkpoint_code":"CP-1","checkpoint_id":"cp-1","key_id":"test-key",'
        '"not_after":"2026-12-11T12:00:00Z","site_id":"BLD-A","v":2}',
      );
    });

    test('keeps parsing the legacy pipe payload', () {
      final payload = QrPayload.tryParse('cp-1|CP-1|1700000000|42|c2ln');

      expect(payload, isNotNull);
      expect(payload!.isLegacyPipe, isTrue);
      expect(payload.isV2, isFalse);
      expect(payload.checkpointCode, 'CP-1');
      expect(payload.signingString, 'cp-1|CP-1|1700000000|42');
    });

    test('keeps parsing the v1 JSON payload', () {
      final raw = jsonEncode({
        'checkpoint_id': 'cp-1',
        'version': 1,
        'issued_at': '2026-12-07T11:00:00Z',
        'public_key_id': '1',
        'signature': 'c2ln',
      });

      final payload = QrPayload.tryParse(raw);

      expect(payload, isNotNull);
      expect(payload!.isV2, isFalse);
      expect(payload.isLegacyPipe, isFalse);
      expect(payload.publicKeyId, '1');
    });

    test('rejects JSON without a checkpoint id or signature', () {
      expect(QrPayload.tryParse('{"v":2,"checkpoint_id":"cp-1"}'), isNull);
      expect(QrPayload.tryParse('bukan qr'), isNull);
    });
  });
}
