import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:secpat_mobile/core/network/api_client.dart';
import 'package:secpat_mobile/features/master_sync/data/datasources/master_sync_remote_datasource.dart';

class _MockApiClient extends Mock implements ApiClient {}

void main() {
  test('fetchPriorities reads the server incident-priorities endpoint',
      () async {
    final client = _MockApiClient();
    when(() => client.get<dynamic>(any())).thenAnswer((invocation) async {
      return Response(
        requestOptions:
            RequestOptions(path: invocation.positionalArguments.first as String),
        statusCode: 200,
        data: {
          'data': [
            {
              'id': 'p1',
              'code': 'medium',
              'name': 'Sedang',
              'severity_order': 20,
              'created_at': '2026-12-09T17:41:21Z',
            },
          ],
        },
      );
    });

    final priorities =
        await MasterSyncRemoteDataSourceImpl(client).fetchPriorities();

    expect(priorities.single.code, 'medium');
    verify(() => client.get<dynamic>('/api/v1/incident-priorities')).called(1);
  });
}
