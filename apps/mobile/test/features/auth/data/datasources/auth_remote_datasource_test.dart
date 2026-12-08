import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/security/secure_storage.dart';
import 'package:secpat_mobile/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:secpat_mobile/features/auth/domain/entities/auth_result.dart';

class _CapturingAdapter implements HttpClientAdapter {
  RequestOptions? lastOptions;
  dynamic lastData;
  int statusCode;
  String responseBody;

  _CapturingAdapter({this.statusCode = 200, this.responseBody = '{}'});

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastOptions = options;
    if (requestStream != null) {
      final chunks = <int>[];
      await for (final chunk in requestStream) {
        chunks.addAll(chunk);
      }
      lastData = utf8.decode(chunks);
    } else {
      lastData = options.data;
    }
    return ResponseBody.fromString(
      responseBody,
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _MemorySecureStorage implements SecureStorage {
  final Map<String, String> values = {};

  @override
  Future<void> clearAuth() async {}

  @override
  Future<void> clearOfflineTicket() async {}

  @override
  Future<String?> getAuthToken() async => values['auth_token'];

  @override
  Future<String?> getCachedUserJson() async => values['cached_user'];

  @override
  Future<String?> getCsrfToken() async => null;

  @override
  Future<String?> getEncryptionKey() async => null;

  @override
  Future<String?> getOfflineTicket() async => null;

  @override
  Future<DateTime?> getOfflineTicketExpiry() async => null;

  @override
  Future<String> getOrCreateDeviceUuid() async {
    return values.putIfAbsent('device_uuid', () => 'test-device-uuid');
  }

  @override
  Future<String?> getServerDeviceId() async => values['server_device_id'];

  @override
  Future<void> setServerDeviceId(String id) async {
    values['server_device_id'] = id;
  }

  @override
  Future<void> setAuthToken(String token, DateTime expiry) async {}

  @override
  Future<void> setCachedUserJson(String json) async {}

  @override
  Future<void> setCsrfToken(String token) async {}

  @override
  Future<void> setEncryptionKey(String key) async {}

  @override
  Future<void> setOfflineTicket(String ticket, DateTime expiry) async {}
}

Map<String, dynamic> _body(dynamic raw) {
  if (raw == null) return {};
  if (raw is Map) return Map<String, dynamic>.from(raw);
  if (raw is String) return jsonDecode(raw) as Map<String, dynamic>;
  throw StateError('Unexpected request body type: ${raw.runtimeType}');
}

void main() {
  const loginResponse = '''
  {
    "token": "1|secret",
    "abilities": ["role:guard", "device:device-1"],
    "device": null,
    "user": {
      "id": "user-1",
      "name": "Guard Satu",
      "username": "guard1",
      "email": null,
      "phone": null,
      "role": "guard",
      "status": "active"
    }
  }
  ''';

  test('login posts to /api/v1/auth/login with login + device payload',
      () async {
    final adapter = _CapturingAdapter(responseBody: loginResponse);
    final dio = Dio()..httpClientAdapter = adapter;
    final dataSource = AuthRemoteDataSourceImpl.withDio(
      dio,
      _MemorySecureStorage(),
      baseUrl: 'https://secpat.example.com',
    );

    final result = await dataSource.login('guard1', 'secret');

    expect(result, isA<AuthenticatedResult>());
    expect(adapter.lastOptions!.method, 'POST');
    expect(
      adapter.lastOptions!.uri.toString(),
      'https://secpat.example.com/api/v1/auth/login',
    );

    final body = _body(adapter.lastData);
    expect(body['login'], 'guard1');
    expect(body.containsKey('username'), isFalse);
    expect(body['password'], 'secret');
    expect(body['device_name'], isNotEmpty);
    final device = Map<String, dynamic>.from(body['device'] as Map);
    expect(device['device_uuid'], 'test-device-uuid');
    expect(device['device_name'], isNotEmpty);
    expect(device['platform'], anyOf('android', 'ios'));
  });

  test('login returns FailureResult with the backend message on 401',
      () async {
    final adapter = _CapturingAdapter(
      statusCode: 401,
      responseBody:
          '{"message":"Invalid credentials.","code":"INVALID_CREDENTIALS"}',
    );
    final dio = Dio()..httpClientAdapter = adapter;
    final dataSource = AuthRemoteDataSourceImpl.withDio(
      dio,
      _MemorySecureStorage(),
      baseUrl: 'https://secpat.example.com',
    );

    final result = await dataSource.login('guard1', 'wrong');

    expect(result, isA<FailureResult>());
    expect((result as FailureResult).message, 'Invalid credentials.');
  });

  test('logout posts to /api/v1/auth/logout', () async {
    final adapter = _CapturingAdapter(responseBody: '{"message":"Logged out."}');
    final dio = Dio()..httpClientAdapter = adapter;
    final dataSource = AuthRemoteDataSourceImpl.withDio(
      dio,
      _MemorySecureStorage(),
      baseUrl: 'https://secpat.example.com',
    );

    await dataSource.logout();

    expect(adapter.lastOptions!.method, 'POST');
    expect(
      adapter.lastOptions!.uri.toString(),
      'https://secpat.example.com/api/v1/auth/logout',
    );
  });

  test('me gets /api/v1/auth/me and returns the user payload', () async {
    final adapter = _CapturingAdapter(
      responseBody: '{"data": {"id": "user-1", "name": "Guard Satu", '
          '"username": "guard1", "email": null, "phone": null, '
          '"role": "guard", "status": "active"}}',
    );
    final dio = Dio()..httpClientAdapter = adapter;
    final dataSource = AuthRemoteDataSourceImpl.withDio(
      dio,
      _MemorySecureStorage(),
      baseUrl: 'https://secpat.example.com',
    );

    final user = await dataSource.me();

    expect(adapter.lastOptions!.method, 'GET');
    expect(
      adapter.lastOptions!.uri.toString(),
      'https://secpat.example.com/api/v1/auth/me',
    );
    expect(user!.id, 'user-1');
  });
}
