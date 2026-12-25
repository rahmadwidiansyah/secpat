import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:secpat_mobile/core/network/api_client.dart';
import 'package:secpat_mobile/features/update/data/update_api_service.dart';

import 'update_test_support.dart';

class _MockApiClient extends Mock implements ApiClient {}

void main() {
  late _MockApiClient client;
  late UpdateApiService service;

  setUp(() {
    client = _MockApiClient();
    service = UpdateApiService(apiClient: client);
  });

  test('fetches normal update metadata for stable channel', () async {
    when(
      () => client.get<dynamic>(
        any(),
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: '/api/v1/mobile/update/android'),
        statusCode: 200,
        data: {'success': true, 'data': testUpdateJson()},
      ),
    );

    final info = await service.fetchLatest();

    expect(info, isNotNull);
    expect(info!.version, '0.2.3');
    expect(info.versionCode, 2003);
    verify(
      () => client.get<dynamic>(
        '/api/v1/mobile/update/android',
        queryParameters: {'channel': 'stable'},
      ),
    ).called(1);
  });

  test('returns null when server has no release (HTTP 404)', () async {
    when(
      () => client.get<dynamic>(
        any(),
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/api/v1/mobile/update/android'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/api/v1/mobile/update/android'),
          statusCode: 404,
          data: {
            'success': false,
            'error': {
              'code': 'UPDATE_NOT_AVAILABLE',
              'message': 'Belum ada rilis.',
            },
          },
        ),
      ),
    );

    expect(await service.fetchLatest(), isNull);
  });

  test('maps timeout to friendly UpdateApiException', () async {
    when(
      () => client.get<dynamic>(
        any(),
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/api/v1/mobile/update/android'),
        type: DioExceptionType.connectionTimeout,
      ),
    );

    await expectLater(
      service.fetchLatest(),
      throwsA(
        isA<UpdateApiException>().having(
          (error) => error.message,
          'message',
          contains('habis waktu'),
        ),
      ),
    );
  });

  test('rejects malformed response envelope', () async {
    when(
      () => client.get<dynamic>(
        any(),
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: '/api/v1/mobile/update/android'),
        statusCode: 200,
        data: {
          'success': false,
          'error': {'code': 'X'},
        },
      ),
    );

    await expectLater(
      service.fetchLatest(),
      throwsA(isA<UpdateApiException>()),
    );
  });

  test('rejects metadata for a different app id or channel', () async {
    when(
      () => client.get<dynamic>(
        any(),
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: '/api/v1/mobile/update/android'),
        statusCode: 200,
        data: {
          'success': true,
          'data': testUpdateJson(appId: 'com.example.other'),
        },
      ),
    );

    await expectLater(
      service.fetchLatest(),
      throwsA(isA<UpdateApiException>()),
    );
  });

  test('rejects metadata with invalid manifest data', () async {
    when(
      () => client.get<dynamic>(
        any(),
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: '/api/v1/mobile/update/android'),
        statusCode: 200,
        data: {
          'success': true,
          'data': testUpdateJson(downloadUrl: 'https://evil.example/app.apk'),
        },
      ),
    );

    await expectLater(
      service.fetchLatest(),
      throwsA(isA<UpdateApiException>()),
    );
  });
}
