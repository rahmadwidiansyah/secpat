import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/core/network/api_client.dart';

/// Outcome of an on-duty toggle: the effective state plus a reason when the
/// server could not confirm it.
class PresenceResult {
  const PresenceResult({required this.online, this.error});

  final bool online;
  final String? error;
}

/// On-duty presence ("online") is its own state: not a duty session check-in
/// and not a patrol round. The server decides who counts as online (it also
/// drives the SOS buzzer), so going online needs connectivity while going
/// offline is always honoured locally.
class PresenceRepository {
  PresenceRepository({
    required ApiClient apiClient,
    required AppDatabase database,
  })  : _apiClient = apiClient,
        _database = database;

  static const _stateKey = 'presence_online';

  final ApiClient _apiClient;
  final AppDatabase _database;

  Future<bool> isOnDuty() async {
    final raw = await _database.syncStateDao.getSyncState(_stateKey);
    return raw == '1';
  }

  /// Reads the server's view of this guard's presence so the header badge
  /// does not stay stale after the app resumes. Falls back to the locally
  /// stored state when offline.
  Future<bool> refresh() async {
    try {
      final response = await _apiClient.get<Map<String, dynamic>>(
        '/api/v1/presence',
      );
      final data = response.data?['data'];
      final online = data is Map && data['online'] == true;
      await _database.syncStateDao.setSyncState(_stateKey, online ? '1' : '0');
      return online;
    } catch (_) {
      return isOnDuty();
    }
  }

  Future<PresenceResult> setOnDuty(bool online) async {
    if (!online) {
      try {
        await _apiClient.post<Map<String, dynamic>>(
          '/api/v1/presence',
          data: {'status': 'offline'},
        );
      } catch (_) {
        // Offline is always honoured locally.
      }
      await _database.syncStateDao.setSyncState(_stateKey, '0');
      return const PresenceResult(online: false);
    }

    final position = await _currentPosition();

    try {
      final response = await _apiClient.post<Map<String, dynamic>>(
        '/api/v1/presence',
        data: {
          'status': 'online',
          if (position != null) 'latitude': position.latitude,
          if (position != null) 'longitude': position.longitude,
        },
      );
      final data = response.data?['data'];
      final confirmed = data is Map && data['online'] == true;
      if (!confirmed) {
        return const PresenceResult(
          online: false,
          error: 'Server belum mengonfirmasi status On Duty.',
        );
      }
      await _database.syncStateDao.setSyncState(_stateKey, '1');
      return const PresenceResult(online: true);
    } on DioException catch (error) {
      final body = error.response?.data;
      final code = body is Map ? body['code']?.toString() : null;
      return PresenceResult(
        online: false,
        error: switch (code) {
          'OUTSIDE_OFFICE_AREA' =>
            'Anda di luar area kantor. Mendekat dulu atau minta supervisor mematikan cek lokasi.',
          'LOCATION_REQUIRED' =>
            'Lokasi tidak terdeteksi. Aktifkan GPS lalu coba lagi.',
          _ => 'Butuh koneksi internet untuk On Duty.',
        },
      );
    } catch (_) {
      return const PresenceResult(
        online: false,
        error: 'Butuh koneksi internet untuk On Duty.',
      );
    }
  }

  Future<Position?> _currentPosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 6),
        ),
      );
    } catch (_) {
      try {
        return await Geolocator.getLastKnownPosition();
      } catch (_) {
        return null;
      }
    }
  }

  /// Refreshes the server heartbeat while online. Failures are swallowed so
  /// sync work is never blocked by presence.
  Future<void> heartbeat() async {
    if (!await isOnDuty()) return;
    try {
      await _apiClient.post<Map<String, dynamic>>(
        '/api/v1/presence',
        data: {'status': 'online'},
      );
    } catch (_) {
      // The server marks the guard offline after the heartbeat window.
    }
  }
}
