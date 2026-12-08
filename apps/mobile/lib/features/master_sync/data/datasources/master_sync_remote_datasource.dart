import 'package:secpat_mobile/core/network/api_client.dart';
import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';

abstract class MasterSyncRemoteDataSource {
  Future<Map<String, dynamic>> fetchBootstrap();
  Future<List<IncidentPriority>> fetchPriorities();
}

class MasterSyncRemoteDataSourceImpl implements MasterSyncRemoteDataSource {
  final ApiClient _apiClient;

  MasterSyncRemoteDataSourceImpl(this._apiClient);

  @override
  Future<Map<String, dynamic>> fetchBootstrap() async {
    final response = await _apiClient.get('/api/v1/bootstrap');
    final body = response.data;
    if (response.statusCode == 200 && body is Map) {
      return Map<String, dynamic>.from(body);
    }
    throw Exception('Bootstrap failed: ${response.statusCode}');
  }

  @override
  Future<List<IncidentPriority>> fetchPriorities() async {
    final response = await _apiClient.get('/api/v1/incidents/priorities');
    final body = response.data;
    if (response.statusCode != 200) {
      throw Exception('Priorities failed: ${response.statusCode}');
    }
    // Server mengembalikan {"data": [...]}; toleransi list polos untuk
    // kompatibilitas klien lama.
    final rawList = body is Map ? body['data'] : body;
    if (rawList is! List) return const [];
    return rawList
        .whereType<Map>()
        .map((item) => _mapPriority(Map<String, dynamic>.from(item)))
        .toList();
  }

  IncidentPriority _mapPriority(Map<String, dynamic> json) {
    return IncidentPriority(
      id: json['id'] as String,
      code: json['code'] as String,
      name: json['name'] as String,
      color: json['color'] as String?,
      sortOrder: (json['sort_order'] ?? json['severity_order']) as int? ?? 0,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}
