import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/face_verification/domain/entities/face_verification_params.dart';

void main() {
  final performedAt = DateTime.utc(2026, 12, 8, 10, 30);

  group('FaceVerificationParams.toPayload', () {
    test('menghasilkan snake_case dan omit field null (termasuk similarity_score)', () {
      final params = FaceVerificationParams(
        purpose: 'manual',
        result: 'unavailable',
        performedAtDevice: performedAt,
      );

      final payload = params.toPayload();

      expect(payload['purpose'], 'manual');
      expect(payload['result'], 'unavailable');
      expect(payload['performed_at_device'], performedAt.toIso8601String());
      expect(payload.containsKey('similarity_score'), isFalse);
      expect(payload.containsKey('liveness_result'), isFalse);
      expect(payload.containsKey('model_version'), isFalse);
      expect(payload.containsKey('threshold_profile'), isFalse);
      expect(payload.containsKey('duty_session_id'), isFalse);
      expect(payload.containsKey('patrol_session_id'), isFalse);
      expect(payload.containsKey('patrol_event_id'), isFalse);
      expect(payload.containsKey('event_type'), isFalse);
    });

    test('menyertakan field opsional yang diisi', () {
      final params = FaceVerificationParams(
        purpose: 'random_selfie',
        result: 'passed',
        livenessResult: 'passed',
        modelVersion: 'mobilefacenet-x',
        thresholdProfile: 'default',
        similarityScore: 0.92,
        performedAtDevice: performedAt,
        dutySessionId: 'duty-1',
        patrolSessionId: 'patrol-1',
        patrolEventId: 'event-1',
        eventType: 'face.verification_completed',
      );

      final payload = params.toPayload();

      expect(payload['purpose'], 'random_selfie');
      expect(payload['result'], 'passed');
      expect(payload['liveness_result'], 'passed');
      expect(payload['model_version'], 'mobilefacenet-x');
      expect(payload['threshold_profile'], 'default');
      expect(payload['similarity_score'], 0.92);
      expect(payload['duty_session_id'], 'duty-1');
      expect(payload['patrol_session_id'], 'patrol-1');
      expect(payload['patrol_event_id'], 'event-1');
      expect(payload['event_type'], 'face.verification_completed');
      expect(payload['performed_at_device'], performedAt.toIso8601String());
    });
  });
}
