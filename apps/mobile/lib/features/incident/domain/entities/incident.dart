class Incident {
  final String id;
  final String? reportNumber;
  final String title;
  final String description;
  final String status; // canonical server status; see IncidentStatus
  final String? priorityId;
  final String? categoryId;
  final String reporterUserId;
  final String? reporterName;
  final String? dutySessionId;
  final String? patrolSessionId;
  final String? checkpointId;
  final String? buildingId;
  final String? zoneId;
  final String? roomId;
  final DateTime? occurredAtDevice;
  final DateTime? reportedAtDevice;
  final DateTime? receivedAtServer;
  final double? latitude;
  final double? longitude;
  final double? gpsAccuracyM;
  final DateTime? resolvedAt;
  final DateTime? closedAt;
  final String acknowledgementState;
  final bool canAcknowledge;
  final int recipientsTotal;
  final int recipientsAcknowledged;
  final DateTime? myAcknowledgedAt;
  final DateTime? acknowledgedAtDevice;
  final String? acknowledgementError;
  final String idempotencyKey;

  Incident({
    required this.id,
    this.reportNumber,
    required this.title,
    required this.description,
    required this.status,
    this.priorityId,
    this.categoryId,
    required this.reporterUserId,
    this.reporterName,
    this.dutySessionId,
    this.patrolSessionId,
    this.checkpointId,
    this.buildingId,
    this.zoneId,
    this.roomId,
    this.occurredAtDevice,
    this.reportedAtDevice,
    this.receivedAtServer,
    this.latitude,
    this.longitude,
    this.gpsAccuracyM,
    this.resolvedAt,
    this.closedAt,
    this.acknowledgementState = 'none',
    this.canAcknowledge = false,
    this.recipientsTotal = 0,
    this.recipientsAcknowledged = 0,
    this.myAcknowledgedAt,
    this.acknowledgedAtDevice,
    this.acknowledgementError,
    required this.idempotencyKey,
  });

  Incident copyWith({
    String? id,
    String? reportNumber,
    String? title,
    String? description,
    String? status,
    String? priorityId,
    String? categoryId,
    String? reporterUserId,
    String? reporterName,
    String? dutySessionId,
    String? patrolSessionId,
    String? checkpointId,
    String? buildingId,
    String? zoneId,
    String? roomId,
    DateTime? occurredAtDevice,
    DateTime? reportedAtDevice,
    DateTime? receivedAtServer,
    double? latitude,
    double? longitude,
    double? gpsAccuracyM,
    DateTime? resolvedAt,
    DateTime? closedAt,
    String? acknowledgementState,
    bool? canAcknowledge,
    int? recipientsTotal,
    int? recipientsAcknowledged,
    DateTime? myAcknowledgedAt,
    DateTime? acknowledgedAtDevice,
    String? acknowledgementError,
    String? idempotencyKey,
  }) {
    return Incident(
      id: id ?? this.id,
      reportNumber: reportNumber ?? this.reportNumber,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      priorityId: priorityId ?? this.priorityId,
      categoryId: categoryId ?? this.categoryId,
      reporterUserId: reporterUserId ?? this.reporterUserId,
      reporterName: reporterName ?? this.reporterName,
      dutySessionId: dutySessionId ?? this.dutySessionId,
      patrolSessionId: patrolSessionId ?? this.patrolSessionId,
      checkpointId: checkpointId ?? this.checkpointId,
      buildingId: buildingId ?? this.buildingId,
      zoneId: zoneId ?? this.zoneId,
      roomId: roomId ?? this.roomId,
      occurredAtDevice: occurredAtDevice ?? this.occurredAtDevice,
      reportedAtDevice: reportedAtDevice ?? this.reportedAtDevice,
      receivedAtServer: receivedAtServer ?? this.receivedAtServer,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      gpsAccuracyM: gpsAccuracyM ?? this.gpsAccuracyM,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      closedAt: closedAt ?? this.closedAt,
      acknowledgementState: acknowledgementState ?? this.acknowledgementState,
      canAcknowledge: canAcknowledge ?? this.canAcknowledge,
      recipientsTotal: recipientsTotal ?? this.recipientsTotal,
      recipientsAcknowledged:
          recipientsAcknowledged ?? this.recipientsAcknowledged,
      myAcknowledgedAt: myAcknowledgedAt ?? this.myAcknowledgedAt,
      acknowledgedAtDevice: acknowledgedAtDevice ?? this.acknowledgedAtDevice,
      acknowledgementError: acknowledgementError ?? this.acknowledgementError,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    );
  }
}

class IncidentPriority {
  final String id;
  final String code; // urgent, normal, low
  final String name;
  final String? color;
  final int sortOrder;
  final DateTime createdAt;

  IncidentPriority({
    required this.id,
    required this.code,
    required this.name,
    this.color,
    required this.sortOrder,
    required this.createdAt,
  });
}
