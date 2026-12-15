import 'package:secpat_mobile/core/network/api_client.dart';

/// Sends the SOS alert; the server broadcasts the buzzer to every online
/// guard and records it as an urgent incident.
class SosRepository {
  SosRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<void> send({String? note}) async {
    await _apiClient.post<Map<String, dynamic>>(
      '/api/v1/sos',
      data: {
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
  }
}
