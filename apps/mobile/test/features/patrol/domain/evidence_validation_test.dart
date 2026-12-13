import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/patrol/domain/evidence_validation.dart';

void main() {
  group('evidenceIssue', () {
    test('foto wajib tanpa foto dan tanpa alasan -> photo', () {
      expect(
        evidenceIssue(
          photoRequired: true,
          hasPhoto: false,
          selfieRequired: false,
          hasSelfie: false,
        ),
        'photo',
      );
    });

    test('foto wajib dengan alasan >= 10 karakter -> lolos', () {
      expect(
        evidenceIssue(
          photoRequired: true,
          hasPhoto: false,
          selfieRequired: false,
          hasSelfie: false,
          photoUnavailableReason: 'Kamera perangkat rusak',
        ),
        isNull,
      );
    });

    test('alasan foto terlalu pendek -> photo', () {
      expect(
        evidenceIssue(
          photoRequired: true,
          hasPhoto: false,
          selfieRequired: false,
          hasSelfie: false,
          photoUnavailableReason: 'rusak',
        ),
        'photo',
      );
    });

    test('selfie acak tanpa selfie dan tanpa alasan -> selfie', () {
      expect(
        evidenceIssue(
          photoRequired: false,
          hasPhoto: false,
          selfieRequired: true,
          hasSelfie: false,
        ),
        'selfie',
      );
    });

    test('foto wajib dengan foto -> lolos tanpa alasan', () {
      expect(
        evidenceIssue(
          photoRequired: true,
          hasPhoto: true,
          selfieRequired: false,
          hasSelfie: false,
        ),
        isNull,
      );
    });

    test('selfie wajib dengan alasan yang valid -> lolos', () {
      expect(
        evidenceIssue(
          photoRequired: false,
          hasPhoto: false,
          selfieRequired: true,
          hasSelfie: false,
          selfieUnavailableReason: 'Kamera depan tidak berfungsi',
        ),
        isNull,
      );
    });
  });
}
