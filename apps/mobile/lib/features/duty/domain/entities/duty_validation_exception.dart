/// A local business-rule failure for duty check-in/check-out. The message is
/// already user-facing Indonesian so the BLoC can surface it directly.
class DutyValidationException implements Exception {
  final String message;

  const DutyValidationException(this.message);

  @override
  String toString() => message;
}
