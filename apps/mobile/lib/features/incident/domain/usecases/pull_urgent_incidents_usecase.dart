import 'package:secpat_mobile/features/incident/domain/repositories/incident_repository.dart';
import 'package:secpat_mobile/features/incident/data/datasources/incident_remote_datasource.dart';

class PullUrgentIncidentsUseCase {
  final IncidentRepository _repository;
  final IncidentRemoteDataSource _remoteDataSource;

  PullUrgentIncidentsUseCase(this._repository, this._remoteDataSource);

  Future<void> call() async {
    final urgentIncidents = await _remoteDataSource.pullUrgentIncidents();

    for (final incident in urgentIncidents) {
      await _repository.upsertIncident(incident);
    }
  }
}
