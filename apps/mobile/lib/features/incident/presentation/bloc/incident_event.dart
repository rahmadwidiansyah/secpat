part of 'incident_bloc.dart';

abstract class IncidentEvent extends Equatable {
  const IncidentEvent();

  @override
  List<Object?> get props => [];
}

class LoadUrgentIncidents extends IncidentEvent {
  const LoadUrgentIncidents();
}

class AcknowledgeIncident extends IncidentEvent {
  final String incidentId;

  const AcknowledgeIncident(this.incidentId);

  @override
  List<Object?> get props => [incidentId];
}

class RefreshUrgentIncidents extends IncidentEvent {
  const RefreshUrgentIncidents();
}
