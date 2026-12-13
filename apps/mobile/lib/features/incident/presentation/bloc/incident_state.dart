part of 'incident_bloc.dart';

enum IncidentStatus { initial, loading, loaded, error }

class IncidentState extends Equatable {
  final IncidentStatus status;
  final List<Incident> urgentIncidents;
  final String? errorMessage;

  const IncidentState({
    this.status = IncidentStatus.initial,
    this.urgentIncidents = const [],
    this.errorMessage,
  });

  IncidentState copyWith({
    IncidentStatus? status,
    List<Incident>? urgentIncidents,
    String? errorMessage,
  }) {
    return IncidentState(
      status: status ?? this.status,
      urgentIncidents: urgentIncidents ?? this.urgentIncidents,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, urgentIncidents, errorMessage];
}
