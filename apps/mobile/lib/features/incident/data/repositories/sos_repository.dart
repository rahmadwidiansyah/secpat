import 'package:secpat_mobile/core/network/api_client.dart';

/// Sends the SOS alert; the server broadcasts the buzzer to every online
/// guard and records it as an urgent incident.
class SosRepository {
  SosRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  /// Returns the number of recipients that can receive the SOS push.
  /// `null` means the server did not provide the field (older server).
  Future<int?> send({String? note}) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/api/v1/sos',
      data: {
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      final value = data['recipient_count'];
      if (value is int) return value;
      if (value is num) return value.toInt();
    }
    return null;
  }
}
