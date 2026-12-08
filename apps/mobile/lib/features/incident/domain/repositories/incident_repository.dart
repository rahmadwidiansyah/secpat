import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';

abstract class IncidentRepository {
  Future<Incident> createIncident(CreateIncidentParams params);
  Future<List<IncidentPriority>> getPriorities();
  Future<List<Incident>> getMyIncidents(String userId);
  Future<void> acknowledgeIncident(String incidentId);
  Future<void> upsertIncident(Incident incident);
  Future<List<Incident>> getUrgentIncidents();
}

class CreateIncidentParams {
  final String title;
  final String description;
  final String priorityId;
  final String reporterUserId;
  final String? dutySessionId;
  final String? patrolSessionId;
  final String? checkpointId;
  final double? latitude;
  final double? longitude;
  final double? gpsAccuracyM;
  final DateTime occurredAtDevice;
  final List<IncidentPhotoParams> photos;

  CreateIncidentParams({
    required this.title,
    required this.description,
    required this.priorityId,
    this.reporterUserId = 'current-user',
    this.dutySessionId,
    this.patrolSessionId,
    this.checkpointId,
    this.latitude,
    this.longitude,
    this.gpsAccuracyM,
    required this.occurredAtDevice,
    this.photos = const [],
  });
}

class IncidentPhotoParams {
  final String filePath;
  final String sha256;
  final int fileSize;
  final String? caption;

  IncidentPhotoParams({
    required this.filePath,
    required this.sha256,
    required this.fileSize,
    this.caption,
  });
}