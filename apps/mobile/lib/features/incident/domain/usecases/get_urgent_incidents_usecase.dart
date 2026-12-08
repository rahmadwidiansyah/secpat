import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';
import 'package:secpat_mobile/features/incident/domain/repositories/incident_repository.dart';

class GetUrgentIncidentsUseCase {
  final IncidentRepository _repository;

  GetUrgentIncidentsUseCase(this._repository);

  Future<List<Incident>> call() async {
    return _repository.getUrgentIncidents();
  }
}
