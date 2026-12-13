import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:secpat_mobile/core/network/certificate_pinning.dart';
import 'package:secpat_mobile/core/security/secure_storage.dart';

class ApiClient {
  late final Dio _dio;
  final SecureStorage _secureStorage;
  final String _baseUrl;

  ApiClient({
    required SecureStorage secureStorage,
    String? baseUrl,
    Dio? dio,
  })  : _secureStorage = secureStorage,
        _baseUrl = baseUrl ??
            const String.fromEnvironment(
              'SECPAT_API_BASE_URL',
              defaultValue: 'https://api.secpat.example.com',
            ) {
    _dio = dio ??
        Dio(BaseOptions(
          baseUrl: _baseUrl,
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ));
    _dio.options.baseUrl = _baseUrl;

    final pin = CertificatePin.fromEnvironment();
    if (pin != null && _dio.httpClientAdapter is IOHttpClientAdapter) {
      (_dio.httpClientAdapter as IOHttpClientAdapter).createHttpClient = () {
        final client = HttpClient();
        client.badCertificateCallback = (certificate, host, port) => pin.matches(certificate);
        return client;
      };
    }

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        // Add auth token if available
        final token = await _secureStorage.getAuthToken();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        // Add CSRF token if available (for Sanctum)
        final csrfToken = await _secureStorage.getCsrfToken();
        if (csrfToken != null) {
          options.headers['X-CSRF-TOKEN'] = csrfToken;
        }
        handler.next(options);
      },
      onResponse: (response, handler) {
        // Save CSRF token from response headers
        final csrfToken = response.headers.value('X-CSRF-TOKEN');
        if (csrfToken != null) {
          _secureStorage.setCsrfToken(csrfToken);
        }
        handler.next(response);
      },
      onError: (DioException error, handler) {
        // Handle 401 - token expired, try refresh
        if (error.response?.statusCode == 401) {
          // Could trigger token refresh here
        }
        handler.next(error);
      },
    ));
  }

  Dio get dio => _dio;

  Future<String> getOrCreateDeviceUuid() async {
    return _secureStorage.getOrCreateDeviceUuid();
  }

  Future<String?> getServerDeviceId() async {
    return _secureStorage.getServerDeviceId();
  }

  Future<void> setServerDeviceId(String id) async {
    await _secureStorage.setServerDeviceId(id);
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return _dio.get<T>(path, queryParameters: queryParameters, options: options);
  }

  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return _dio.post<T>(path, data: data, queryParameters: queryParameters, options: options);
  }

  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return _dio.put<T>(path, data: data, queryParameters: queryParameters, options: options);
  }

  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return _dio.patch<T>(path, data: data, queryParameters: queryParameters, options: options);
  }

  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return _dio.delete<T>(path, data: data, queryParameters: queryParameters, options: options);
  }
}