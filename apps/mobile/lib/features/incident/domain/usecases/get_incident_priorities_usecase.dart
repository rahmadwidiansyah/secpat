import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';
import 'package:secpat_mobile/features/incident/domain/repositories/incident_repository.dart';

class GetIncidentPrioritiesUseCase {
  final IncidentRepository _repository;

  GetIncidentPrioritiesUseCase(this._repository);

  Future<List<IncidentPriority>> call() async {
    return _repository.getPriorities();
  }
}
