import '../../domain/entities/incident.dart';

/// Satu media (foto dokumentasi) milik insiden atau tindak lanjutnya.
class IncidentMediaView {
  final String id;
  final String? mediaRole;
  final String? mimeType;
  final String? downloadPath;
  final String? sha256;
  final DateTime? capturedAt;

  const IncidentMediaView({
    required this.id,
    this.mediaRole,
    this.mimeType,
    this.downloadPath,
    this.sha256,
    this.capturedAt,
  });

  factory IncidentMediaView.fromJson(Map<String, dynamic> json) {
    // Lampiran membungkus media asset di kunci `media`; media tindakan juga.
    final raw = json['media'];
    final media =
        raw is Map ? Map<String, dynamic>.from(raw) : json;
    final captured = media['captured_at_device'];
    return IncidentMediaView(
      id: media['id']?.toString() ?? '',
      mediaRole: media['media_role']?.toString() ??
          json['attachment_type']?.toString(),
      mimeType: media['mime_type']?.toString(),
      downloadPath: media['download_path']?.toString(),
      sha256: media['sha256']?.toString(),
      capturedAt: captured is String ? DateTime.tryParse(captured) : null,
    );
  }

  bool get isImage => mimeType?.startsWith('image/') ?? false;

  static List<IncidentMediaView> listFrom(dynamic value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((item) => IncidentMediaView.fromJson(item.cast<String, dynamic>()))
        .where((media) => media.id.isNotEmpty)
        .toList(growable: false);
  }
}

/// One entry of an incident's read-only chronology.
class IncidentActionView {
  final String id;
  final String type;
  final String? note;
  final String? actorName;
  final DateTime? occurredAt;
  final int mediaCount;
  final List<IncidentMediaView> media;

  const IncidentActionView({
    required this.id,
    required this.type,
    this.note,
    this.actorName,
    this.occurredAt,
    this.mediaCount = 0,
    this.media = const [],
  });

  static DateTime? _parseDate(dynamic value) =>
      value is String ? DateTime.tryParse(value) : null;

  factory IncidentActionView.fromJson(Map<String, dynamic> json) {
    final actor = json['actor'];
    final media = json['media'];
    return IncidentActionView(
      id: json['id']?.toString() ?? '',
      type: json['action_type']?.toString() ?? 'note',
      note: json['note']?.toString(),
      actorName: actor is Map ? actor['name']?.toString() : null,
      occurredAt: _parseDate(json['occurred_at'] ?? json['created_at']),
      mediaCount: media is List ? media.length : 0,
      media: IncidentMediaView.listFrom(media),
    );
  }
}

/// Incident header plus its chronology and attachment count, as returned by
/// `GET /api/v1/incidents/{id}`.
class IncidentDetail {
  final Incident incident;
  final List<IncidentActionView> actions;
  final List<IncidentMediaView> attachments;
  final int attachmentCount;
  final bool isUrgent;
  final bool canAcknowledge;
  final bool fromCache;

  const IncidentDetail({
    required this.incident,
    this.actions = const [],
    this.attachments = const [],
    this.attachmentCount = 0,
    this.isUrgent = false,
    this.canAcknowledge = false,
    this.fromCache = false,
  });

  factory IncidentDetail.fromJson(Map<String, dynamic> json) {
    final actions = json['actions'];
    final attachments = json['attachments'];
    final priority = json['priority'];
    final reporter = json['reporter'];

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
        reporterName: reporter is Map ? reporter['name']?.toString() : null,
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
      attachments: IncidentMediaView.listFrom(attachments),
      isUrgent: priority is Map && priority['code']?.toString() == 'urgent',
      canAcknowledge: json['can_acknowledge'] == true,
    );
  }

  static DateTime? _date(dynamic value) =>
      value is String ? DateTime.tryParse(value) : null;
}
