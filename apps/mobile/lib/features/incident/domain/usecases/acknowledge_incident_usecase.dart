import 'package:secpat_mobile/features/incident/domain/repositories/incident_repository.dart';

class AcknowledgeIncidentUseCase {
  final IncidentRepository _repository;

  AcknowledgeIncidentUseCase(this._repository);

  /// Acknowledge offline-first: update status lokal + enqueue
  /// `incident.acknowledged` ke outbox. Pengiriman ke server ditangani
  /// dispatcher sinkron (REST), bukan pemanggilan remote langsung.
  Future<void> call(String incidentId) async {
    await _repository.acknowledgeIncident(incidentId);
  }
}
