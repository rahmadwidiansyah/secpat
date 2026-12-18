import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/incident/domain/incident_status.dart';

void main() {
  test('acknowledged bukan status insiden', () {
    expect(IncidentStatus.fromWire('acknowledged'), isNull);
  });

  test('enam status kanonik dipetakan', () {
    expect(IncidentStatus.values.map((s) => s.wire).toSet(), {
      'submitted',
      'verified',
      'in_progress',
      'resolved',
      'closed',
      'rejected',
    });
  });

  test('isOpen hanya untuk status aktif', () {
    expect(IncidentStatus.submitted.isOpen, isTrue);
    expect(IncidentStatus.verified.isOpen, isTrue);
    expect(IncidentStatus.inProgress.isOpen, isTrue);
    expect(IncidentStatus.resolved.isOpen, isFalse);
    expect(IncidentStatus.closed.isOpen, isFalse);
    expect(IncidentStatus.rejected.isOpen, isFalse);
  });
}
