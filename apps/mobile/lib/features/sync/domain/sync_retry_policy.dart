import 'package:dio/dio.dart';

/// Network failures and transient server errors are retried; other 4xx are
/// terminal, so a rejected event cannot clog the outbox forever.
bool isRetryableSyncError(Object error) {
  if (error is! DioException) return true;
  final status = error.response?.statusCode;
  if (status == null) return true;
  return status >= 500 || status == 408 || status == 429;
}
