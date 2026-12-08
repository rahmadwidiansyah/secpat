/// Parameter hasil verifikasi wajah yang dilaporkan mobile ke backend
/// (`POST /api/v1/face-verifications`).
///
/// Pada slice tanpa model, satu-satunya nilai `result` yang dihasilkan adalah
/// `unavailable`; `livenessResult`/`modelVersion`/`thresholdProfile`/
/// `similarityScore` kosong. Nilai `result` valid:
/// `passed|failed|manual_review|unavailable`.
class FaceVerificationParams {
  final String purpose;
  final String result;
  final String? livenessResult;
  final String? modelVersion;
  final String? thresholdProfile;
  final double? similarityScore;
  final DateTime performedAtDevice;
  final String? dutySessionId;
  final String? patrolSessionId;
  final String? patrolEventId;
  final String? eventType;

  const FaceVerificationParams({
    required this.purpose,
    required this.result,
    this.livenessResult,
    this.modelVersion,
    this.thresholdProfile,
    this.similarityScore,
    required this.performedAtDevice,
    this.dutySessionId,
    this.patrolSessionId,
    this.patrolEventId,
    this.eventType,
  });

  /// Bangun payload snake_case untuk outbox + REST. Field null di-omit agar
  /// server menerima body minimal (dan tak mengirim skor mentah bila tak ada).
  Map<String, dynamic> toPayload() {
    return {
      'purpose': purpose,
      'result': result,
      if (livenessResult != null) 'liveness_result': livenessResult,
      if (modelVersion != null) 'model_version': modelVersion,
      if (thresholdProfile != null) 'threshold_profile': thresholdProfile,
      if (similarityScore != null) 'similarity_score': similarityScore,
      'performed_at_device': performedAtDevice.toIso8601String(),
      if (dutySessionId != null) 'duty_session_id': dutySessionId,
      if (patrolSessionId != null) 'patrol_session_id': patrolSessionId,
      if (patrolEventId != null) 'patrol_event_id': patrolEventId,
      if (eventType != null) 'event_type': eventType,
    };
  }
}
