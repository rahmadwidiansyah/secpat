import '../../domain/entities/incident.dart';

/// One entry of an incident's read-only chronology.
class IncidentActionView {
  final String id;
  final String type;
  final String? note;
  final String? actorName;
  final DateTime? occurredAt;
  final int mediaCount;

  const IncidentActionView({
    required this.id,
    required this.type,
    this.note,
    this.actorName,
    this.occurredAt,
    this.mediaCount = 0,
  });

  factory IncidentActionView.fromJson(Map<String, dynamic> json) {
    final actor = json['actor'];
    final media = json['media'];
    return IncidentActionView(
      id: json['id']?.toString() ?? '',
      type: json['action_type']?.toString() ?? 'note',
      note: json['note']?.toString(),
      actorName: actor is Map ? actor['name']?.toString() : null,
      occurredAt: json['occurred_at'] is String
          ? DateTime.tryParse(json['occurred_at'] as String)
          : null,
      mediaCount: media is List ? media.length : 0,
    );
  }
}

/// Incident header plus its chronology and attachment count, as returned by
/// `GET /api/v1/incidents/{id}`.
class IncidentDetail {
  final Incident incident;
  final List<IncidentActionView> actions;
  final int attachmentCount;
  final bool isUrgent;

  const IncidentDetail({
    required this.incident,
    this.actions = const [],
    this.attachmentCount = 0,
    this.isUrgent = false,
  });

  factory IncidentDetail.fromJson(Map<String, dynamic> json) {
    final actions = json['actions'];
    final attachments = json['attachments'];
    final priority = json['priority'];

    return IncidentDetail(
      incident: Incident(
        id: json['id']?.toString() ?? '',
        reportNumber: json['report_number']?.toString(),
        title: json['title']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        status: json['status']?.toString() ?? 'submitted',
        priorityId: json['priority_id']?.toString(),
        categoryId: json['category_id']?.toString(),
        reporterUserId: json['reporter_user_id']?.toString() ?? '',
        dutySessionId: json['duty_session_id']?.toString(),
        patrolSessionId: json['patrol_session_id']?.toString(),
        checkpointId: json['checkpoint_id']?.toString(),
        buildingId: json['building_id']?.toString(),
        zoneId: json['zone_id']?.toString(),
        occurredAtDevice: _date(json['occurred_at_device']),
        reportedAtDevice: _date(json['reported_at_device']),
        receivedAtServer: _date(json['received_at_server']),
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        gpsAccuracyM: (json['gps_accuracy_m'] as num?)?.toDouble(),
        resolvedAt: _date(json['resolved_at']),
        closedAt: _date(json['closed_at']),
        idempotencyKey: json['idempotency_key']?.toString() ?? '',
      ),
      actions: actions is List
          ? actions
                .whereType<Map>()
                .map(
                  (a) => IncidentActionView.fromJson(a.cast<String, dynamic>()),
                )
                .toList(growable: false)
          : const [],
      attachmentCount: attachments is List ? attachments.length : 0,
      isUrgent: priority is Map && priority['code']?.toString() == 'urgent',
    );
  }

  static DateTime? _date(dynamic value) =>
      value is String ? DateTime.tryParse(value) : null;
}
