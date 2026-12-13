import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';
import 'package:secpat_mobile/features/incident/domain/repositories/incident_repository.dart';

class CreateIncidentUseCase {
  final IncidentRepository _repository;

  CreateIncidentUseCase(this._repository);

  Future<Incident> call(CreateIncidentParams params) async {
    return _repository.createIncident(params);
  }
}
