import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/core/network/api_client.dart';
import 'package:secpat_mobile/features/presence/data/presence_repository.dart';

class _MockApiClient extends Mock implements ApiClient {}

Response<Map<String, dynamic>> _response(Map<String, dynamic> body) =>
    Response(
      requestOptions: RequestOptions(path: '/api/v1/presence'),
      statusCode: 200,
      data: body,
    );

void main() {
  late AppDatabase db;
  late _MockApiClient api;
  late PresenceRepository repository;

  setUp(() {
    db = AppDatabase.forTesting();
    api = _MockApiClient();
    repository = PresenceRepository(apiClient: api, database: db);
  });

  tearDown(() async {
    await db.close();
  });

  test('refresh aligns the local state with the server presence', () async {
    await db.syncStateDao.setSyncState('presence_online', '1');
    when(() => api.get<Map<String, dynamic>>('/api/v1/presence'))
        .thenAnswer((_) async => _response({
              'data': {'status': 'offline', 'online': false},
            }));

    final online = await repository.refresh();

    expect(online, isFalse);
    expect(await repository.isOnDuty(), isFalse);
  });

  test('refresh stores online when the server confirms it', () async {
    when(() => api.get<Map<String, dynamic>>('/api/v1/presence'))
        .thenAnswer((_) async => _response({
              'data': {'status': 'online', 'online': true},
            }));

    expect(await repository.refresh(), isTrue);
    expect(await repository.isOnDuty(), isTrue);
  });

  test('refresh keeps local state when offline', () async {
    await db.syncStateDao.setSyncState('presence_online', '1');
    when(() => api.get<Map<String, dynamic>>('/api/v1/presence'))
        .thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/api/v1/presence'),
        type: DioExceptionType.connectionError,
      ),
    );

    expect(await repository.refresh(), isTrue);
    expect(await repository.isOnDuty(), isTrue);
  });
}
