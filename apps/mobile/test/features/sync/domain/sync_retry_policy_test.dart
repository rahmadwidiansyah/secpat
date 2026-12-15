import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/sync/domain/sync_retry_policy.dart';

DioException _error(int? status) => DioException(
      requestOptions: RequestOptions(path: '/api/v1/sync/push'),
      response: status == null
          ? null
          : Response<void>(
              statusCode: status,
              requestOptions: RequestOptions(path: '/api/v1/sync/push'),
            ),
    );

void main() {
  test('kegagalan jaringan dan 5xx diulang', () {
    expect(isRetryableSyncError(_error(null)), isTrue);
    expect(isRetryableSyncError(_error(503)), isTrue);
    expect(isRetryableSyncError(_error(429)), isTrue);
  });

  test('4xx selain 408/429 bersifat final', () {
    expect(isRetryableSyncError(_error(422)), isFalse);
    expect(isRetryableSyncError(_error(403)), isFalse);
    expect(isRetryableSyncError(_error(408)), isTrue);
  });
}
