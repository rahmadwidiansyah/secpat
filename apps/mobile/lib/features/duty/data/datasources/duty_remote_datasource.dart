import 'package:secpat_mobile/core/network/api_client.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_session.dart';

abstract class DutyRemoteDataSource {
  Future<DutySession> checkIn({
    required String assignmentId,
    required String guardUserId,
    required String deviceId,
    required DateTime checkInAt,
  });
  Future<DutySession> checkOut({
    required String dutySessionId,
    required DateTime checkOutAt,
  });
  Future<DutySession> syncDutySession(DutySession session);
}

class DutyRemoteDataSourceImpl implements DutyRemoteDataSource {
  final ApiClient _apiClient;

  DutyRemoteDataSourceImpl(this._apiClient);

  @override
  Future<DutySession> checkIn({
    required String assignmentId,
    required String guardUserId,
    required String deviceId,
    required DateTime checkInAt,
  }) async {
    final response = await _apiClient.post('/api/v1/duty/check-in', data: {
      'assignment_id': assignmentId,
      'guard_user_id': guardUserId,
      'device_id': deviceId,
      'check_in_at': checkInAt.toIso8601String(),
    });

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = response.data as Map<String, dynamic>;
      return DutySession(
        id: data['id'] as String,
        assignmentId: data['assignment_id'] as String,
        guardUserId: data['guard_user_id'] as String,
        deviceId: data['device_id'] as String,
        status: data['status'] as String,
        checkInServerAt: DateTime.parse(data['check_in_server_at'] as String),
        checkOutServerAt: data['check_out_server_at'] != null
            ? DateTime.parse(data['check_out_server_at'] as String)
            : null,
        checkInDeviceAt: DateTime.parse(data['check_in_device_at'] as String),
        checkOutDeviceAt: data['check_out_device_at'] != null
            ? DateTime.parse(data['check_out_device_at'] as String)
            : null,
        syncedAt: data['synced_at'] != null
            ? DateTime.parse(data['synced_at'] as String)
            : null,
      );
    }
    throw Exception('Check-in failed: ${response.statusCode}');
  }

  @override
  Future<DutySession> checkOut({
    required String dutySessionId,
    required DateTime checkOutAt,
  }) async {
    final response = await _apiClient.post('/api/v1/duty/check-out', data: {
      'duty_session_id': dutySessionId,
      'check_out_at': checkOutAt.toIso8601String(),
    });

    if (response.statusCode == 200) {
      final data = response.data as Map<String, dynamic>;
      return DutySession(
        id: data['id'] as String,
        assignmentId: data['assignment_id'] as String,
        guardUserId: data['guard_user_id'] as String,
        deviceId: data['device_id'] as String,
        status: data['status'] as String,
        checkInServerAt: DateTime.parse(data['check_in_server_at'] as String),
        checkOutServerAt: data['check_out_server_at'] != null
            ? DateTime.parse(data['check_out_server_at'] as String)
            : null,
        checkInDeviceAt: DateTime.parse(data['check_in_device_at'] as String),
        checkOutDeviceAt: data['check_out_device_at'] != null
            ? DateTime.parse(data['check_out_device_at'] as String)
            : null,
        syncedAt: data['synced_at'] != null
            ? DateTime.parse(data['synced_at'] as String)
            : null,
      );
    }
    throw Exception('Check-out failed: ${response.statusCode}');
  }

  @override
  Future<DutySession> syncDutySession(DutySession session) async {
    final response = await _apiClient.post('/api/v1/duty/sync', data: {
      'id': session.id,
      'assignment_id': session.assignmentId,
      'guard_user_id': session.guardUserId,
      'device_id': session.deviceId,
      'status': session.status,
      'check_in_server_at': session.checkInServerAt?.toIso8601String(),
      'check_out_server_at': session.checkOutServerAt?.toIso8601String(),
      'check_in_device_at': session.checkInDeviceAt?.toIso8601String(),
      'check_out_device_at': session.checkOutDeviceAt?.toIso8601String(),
    });

    if (response.statusCode == 200) {
      final data = response.data as Map<String, dynamic>;
      return DutySession(
        id: data['id'] as String,
        assignmentId: data['assignment_id'] as String,
        guardUserId: data['guard_user_id'] as String,
        deviceId: data['device_id'] as String,
        status: data['status'] as String,
        checkInServerAt: data['check_in_server_at'] != null
            ? DateTime.parse(data['check_in_server_at'] as String)
            : null,
        checkOutServerAt: data['check_out_server_at'] != null
            ? DateTime.parse(data['check_out_server_at'] as String)
            : null,
        checkInDeviceAt: data['check_in_device_at'] != null
            ? DateTime.parse(data['check_in_device_at'] as String)
            : null,
        checkOutDeviceAt: data['check_out_device_at'] != null
            ? DateTime.parse(data['check_out_device_at'] as String)
            : null,
        syncedAt: data['synced_at'] != null
            ? DateTime.parse(data['synced_at'] as String)
            : null,
      );
    }
    throw Exception('Sync failed: ${response.statusCode}');
  }
}