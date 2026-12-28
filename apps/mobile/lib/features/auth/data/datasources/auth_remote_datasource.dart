import 'dart:io';

import 'package:dio/dio.dart';
import 'package:secpat_mobile/core/network/api_client.dart';
import 'package:secpat_mobile/core/security/secure_storage.dart';
import 'package:secpat_mobile/features/auth/domain/entities/auth_result.dart';
import 'package:secpat_mobile/features/auth/domain/entities/user.dart';
import 'package:secpat_mobile/features/update/data/update_platform.dart';

abstract class AuthRemoteDataSource {
  Future<AuthResult> login(String username, String password);
  Future<bool> logout();
  Future<User?> me();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final ApiClient _apiClient;

  AuthRemoteDataSourceImpl(this._apiClient);

  /// Convenience constructor for tests and alternative wiring that provides a
  /// custom [Dio]. [secureStorage] backs the persisted per-device UUID.
  factory AuthRemoteDataSourceImpl.withDio(
    Dio dio,
    SecureStorage secureStorage, {
    String? baseUrl,
  }) {
    return AuthRemoteDataSourceImpl(ApiClient(
      secureStorage: secureStorage,
      baseUrl: baseUrl,
      dio: dio,
    ));
  }

  @override
  Future<AuthResult> login(String username, String password) async {
    try {
      final deviceUuid = await _apiClient.getOrCreateDeviceUuid();
      final platform = Platform.isAndroid ? 'android' : 'ios';
      var deviceName = 'TVRI Security';
      String? appVersion;
      try {
        final updatePlatform = MethodChannelUpdatePlatform();
        final version = await updatePlatform.getCurrentVersion();
        appVersion = version.versionName;
        final model = await updatePlatform.getDeviceModel();
        final label = [model.manufacturer, model.model]
            .whereType<String>()
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .join(' ');
        if (label.isNotEmpty) {
          deviceName = label;
        }
      } catch (_) {
        // Best-effort; login must still work.
      }

      final response = await _apiClient.post('/api/v1/auth/login', data: {
        'login': username,
        'password': password,
        'device_name': deviceName,
        'device': {
          'device_uuid': deviceUuid,
          'device_name': deviceName,
          'platform': platform,
          'app_version': appVersion,
        },
      });

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final userData = data['user'] as Map<String, dynamic>;
        final user = _userFromJson(userData);
        final token = data['token'] as String? ?? '';
        // The backend uses revocable Sanctum tokens with no server-side TTL
        // in the login response; local offline validity is tracked separately.
        final expiry = DateTime.now().add(const Duration(days: 30));

        final boundDevice = data['device'];
        if (boundDevice is Map && boundDevice['id'] != null) {
          await _apiClient.setServerDeviceId(boundDevice['id'].toString());
        }

        return AuthenticatedResult(user, token, expiry);
      }

      final errorData = response.data as Map<String, dynamic>?;
      final message = errorData?['message'] as String? ?? 'Login failed';
      return FailureResult(message);
    } on DioException catch (e) {
      final serverMessage =
          (e.response?.data as Map<String, dynamic>?)?['message'] as String?;

      if (e.response?.statusCode == 401) {
        return FailureResult(serverMessage ?? 'Invalid credentials');
      } else if (e.response?.statusCode == 403) {
        return FailureResult(serverMessage ?? 'Device revoked or blocked');
      } else if (e.response?.statusCode == 409) {
        return FailureResult(
          serverMessage ?? 'Another device is already bound to this account',
        );
      } else if (e.response?.statusCode == 422) {
        return FailureResult(serverMessage ?? 'Validation failed');
      }
      return FailureResult(serverMessage ?? 'Network error: ${e.message}');
    } catch (e) {
      return FailureResult('Unexpected error: $e');
    }
  }

  @override
  Future<bool> logout() async {
    try {
      await _apiClient.post('/api/v1/auth/logout');
      return true;
    } catch (e) {
      // Even if logout fails on server, we clear local data
      return false;
    }
  }

  @override
  Future<User?> me() async {
    final response = await _apiClient.get('/api/v1/auth/me');

    if (response.statusCode == 200) {
      final body = response.data as Map<String, dynamic>;
      final userData = (body['data'] as Map<String, dynamic>?) ??
          (body['user'] as Map<String, dynamic>?);
      if (userData == null) return null;
      return _userFromJson(userData);
    }
    return null;
  }

  static User _userFromJson(Map<String, dynamic> userData) {
    return User(
      id: userData['id'] as String,
      name: userData['name'] as String,
      username: userData['username'] as String,
      email: userData['email'] as String?,
      phone: userData['phone'] as String?,
      role: userData['role'] as String,
      status: userData['status'] as String,
    );
  }
}
