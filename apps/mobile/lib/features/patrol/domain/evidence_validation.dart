/// Minimal length for a guard's explanation when evidence cannot be captured.
const evidenceReasonMinLength = 10;

bool evidenceReasonIsValid(String? reason) =>
    (reason ?? '').trim().length >= evidenceReasonMinLength;

/// First piece of evidence still missing for a checkpoint, or null when the
/// checkpoint may be saved. `photo` / `selfie` map to the user-facing prompts.
String? evidenceIssue({
  required bool photoRequired,
  required bool hasPhoto,
  required bool selfieRequired,
  required bool hasSelfie,
  String? photoUnavailableReason,
  String? selfieUnavailableReason,
}) {
  if (photoRequired && !hasPhoto && !evidenceReasonIsValid(photoUnavailableReason)) {
    return 'photo';
  }

  if (selfieRequired && !hasSelfie && !evidenceReasonIsValid(selfieUnavailableReason)) {
    return 'selfie';
  }

  return null;
}
