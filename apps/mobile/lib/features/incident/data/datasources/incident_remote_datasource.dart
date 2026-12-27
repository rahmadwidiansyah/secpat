import 'package:dio/dio.dart';
import 'package:secpat_mobile/core/network/api_client.dart';
import 'package:secpat_mobile/features/incident/data/models/incident_detail.dart';
import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';

/// Server menolak atau gagal melayani permintaan detail insiden. Dibedakan
/// dari kegagalan jaringan agar repository tidak diam-diam menampilkan cache
/// sebagai detail lengkap.
class IncidentDetailRequestException implements Exception {
  final String message;
  final int? statusCode;

  const IncidentDetailRequestException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

abstract class IncidentRemoteDataSource {
  Future<Incident> createIncident(Incident incident);
  Future<List<IncidentPriority>> getPriorities();
  Future<List<Incident>> getMyIncidents(
    String userId, {
    DateTime? from,
    DateTime? to,
  });
  Future<List<Incident>> pullUrgentIncidents();
  Future<void> acknowledgeIncident(String incidentId);
  Future<IncidentDetail> getIncidentDetail(String incidentId) async {
    throw UnimplementedError('getIncidentDetail');
  }
}

class IncidentRemoteDataSourceImpl implements IncidentRemoteDataSource {
  final ApiClient _apiClient;

  IncidentRemoteDataSourceImpl(this._apiClient);

  @override
  Future<Incident> createIncident(Incident incident) async {
    final response = await _apiClient.post(
      '/api/v1/incidents',
      data: {
        'title': incident.title,
        'description': incident.description,
        'priority_id': incident.priorityId,
        'category_id': incident.categoryId,
        'duty_session_id': incident.dutySessionId,
        'patrol_session_id': incident.patrolSessionId,
        'checkpoint_id': incident.checkpointId,
        'building_id': incident.buildingId,
        'zone_id': incident.zoneId,
        'room_id': incident.roomId,
        'latitude': incident.latitude,
        'longitude': incident.longitude,
        'gps_accuracy_m': incident.gpsAccuracyM,
        'occurred_at_device': incident.occurredAtDevice?.toIso8601String(),
        'idempotency_key': incident.idempotencyKey,
      },
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = response.data as Map<String, dynamic>;
      return _mapJsonToIncident(data);
    }
    throw Exception('Failed to create incident: ${response.statusCode}');
  }

  @override
  Future<List<IncidentPriority>> getPriorities() async {
    final response = await _apiClient.get('/api/v1/incident-priorities');
    if (response.statusCode == 200) {
      final list = _dataList(response.data);
      return list
          .map((item) => _mapJsonToPriority(item as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Failed to fetch priorities: ${response.statusCode}');
  }

  @override
  Future<List<Incident>> getMyIncidents(
    String userId, {
    DateTime? from,
    DateTime? to,
  }) async {
    String day(DateTime value) => value.toIso8601String().split('T').first;
    final response = await _apiClient.get(
      '/api/v1/incidents',
      queryParameters: {
        if (from != null) 'from': day(from),
        if (to != null) 'to': day(to),
      },
    );
    if (response.statusCode == 200) {
      final list = _dataList(response.data);
      return list
          .map((item) => _mapJsonToIncident(item as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Failed to fetch user incidents: ${response.statusCode}');
  }

  @override
  Future<List<Incident>> pullUrgentIncidents() async {
    final response = await _apiClient.get('/api/v1/incidents/urgent');
    if (response.statusCode == 200) {
      final list = _dataList(response.data);
      return list
          .map((item) => _mapJsonToIncident(item as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Failed to pull urgent incidents: ${response.statusCode}');
  }

  @override
  Future<void> acknowledgeIncident(String incidentId) async {
    final response = await _apiClient.post(
      '/api/v1/incidents/$incidentId/acknowledge',
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to acknowledge incident: ${response.statusCode}');
    }
  }

  @override
  Future<IncidentDetail> getIncidentDetail(String incidentId) async {
    try {
      final response = await _apiClient.get('/api/v1/incidents/$incidentId');
      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map<String, dynamic>) {
          // The endpoint wraps the incident in a {data: {...}} envelope.
          final payload = data['data'];
          return IncidentDetail.fromJson(
            payload is Map<String, dynamic> ? payload : data,
          );
        }
        throw const IncidentDetailRequestException(
          'Detail laporan tidak valid.',
        );
      }
      throw IncidentDetailRequestException(
        'Detail laporan belum bisa dimuat (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    } on DioException catch (error) {
      final statusCode = error.response?.statusCode;
      if (statusCode == null) {
        // Gangguan jaringan: biarkan repository memakai cache lokal.
        rethrow;
      }
      throw IncidentDetailRequestException(
        statusCode == 404
            ? 'Laporan insiden tidak ditemukan.'
            : 'Detail laporan belum bisa dimuat.',
        statusCode: statusCode,
      );
    }
  }

  Incident _mapJsonToIncident(Map<String, dynamic> json) {
    return Incident(
      id: json['id'] as String,
      reportNumber: json['report_number'] as String?,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      status: json['status'] as String? ?? 'submitted',
      priorityId: json['priority_id'] as String?,
      categoryId: json['category_id'] as String?,
      reporterUserId: json['reporter_user_id'] as String? ?? '',
      reporterName: (json['reporter'] as Map<String, dynamic>?)?['name'] as String?,
      dutySessionId: json['duty_session_id'] as String?,
      patrolSessionId: json['patrol_session_id'] as String?,
      checkpointId: json['checkpoint_id'] as String?,
      buildingId: json['building_id'] as String?,
      zoneId: json['zone_id'] as String?,
      roomId: json['room_id'] as String?,
      occurredAtDevice: json['occurred_at_device'] != null
          ? DateTime.parse(json['occurred_at_device'] as String)
          : null,
      reportedAtDevice: json['reported_at_device'] != null
          ? DateTime.parse(json['reported_at_device'] as String)
          : null,
      receivedAtServer: json['received_at_server'] != null
          ? DateTime.parse(json['received_at_server'] as String)
          : null,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      gpsAccuracyM: (json['gps_accuracy_m'] as num?)?.toDouble(),
      resolvedAt: json['resolved_at'] != null
          ? DateTime.parse(json['resolved_at'] as String)
          : null,
      closedAt: json['closed_at'] != null
          ? DateTime.parse(json['closed_at'] as String)
          : null,
      canAcknowledge: json['can_acknowledge'] == true,
      recipientsTotal: (json['recipients_total'] as num?)?.toInt() ?? 0,
      recipientsAcknowledged:
          (json['recipients_acknowledged'] as num?)?.toInt() ?? 0,
      myAcknowledgedAt: json['my_acknowledged_at'] != null
          ? DateTime.parse(json['my_acknowledged_at'] as String)
          : null,
      idempotencyKey: json['idempotency_key'] as String? ?? '',
    );
  }

  /// Server responses are `{data: [...]}`; tolerate a bare list for older
  /// clients.
  static List<dynamic> _dataList(dynamic body) {
    if (body is List) return body;
    if (body is Map && body['data'] is List) return body['data'] as List;
    return const [];
  }

  IncidentPriority _mapJsonToPriority(Map<String, dynamic> json) {
    return IncidentPriority(
      id: json['id'] as String,
      code: json['code'] as String,
      name: json['name'] as String,
      color: json['color'] as String?,
      sortOrder: json['sort_order'] as int? ?? 0,
      createdAt: DateTime.parse(
        json['created_at'] as String? ?? DateTime.now().toIso8601String(),
      ),
    );
  }
}
