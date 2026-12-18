import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';
import 'package:secpat_mobile/features/incident/presentation/screens/incident_feed_screen.dart';

Incident _incident(String id, String status) => Incident(
      id: id,
      title: id,
      description: id,
      status: status,
      reporterUserId: 'guard-1',
      idempotencyKey: id,
    );

void main() {
  final items = [
    _incident('submitted', 'submitted'),
    _incident('verified', 'verified'),
    _incident('in-progress', 'in_progress'),
    _incident('acknowledged', 'acknowledged'),
    _incident('resolved', 'resolved'),
  ];

  test('Diproses memuat verified dan in_progress, bukan acknowledged', () {
    final result = applyIncidentFilter(items, IncidentFilter.inProgress);
    expect(result.map((i) => i.id), ['verified', 'in-progress']);
  });

  test('Selesai memuat resolved dan closed', () {
    final result = applyIncidentFilter(
      [...items, _incident('closed', 'closed')],
      IncidentFilter.resolved,
    );
    expect(result.map((i) => i.id), ['resolved', 'closed']);
  });
}
