import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:secpat_mobile/core/network/api_client.dart';
import 'package:secpat_mobile/features/incident/data/datasources/incident_remote_datasource.dart';

class _MockApiClient extends Mock implements ApiClient {}

Response<dynamic> _response(String path, dynamic data) => Response(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: data,
    );

void main() {
  test('getPriorities reads the {data: [...]} envelope from incident-priorities',
      () async {
    final client = _MockApiClient();
    when(() => client.get<dynamic>('/api/v1/incident-priorities'))
        .thenAnswer((_) async => _response('/api/v1/incident-priorities', {
              'data': [
                {
                  'id': 'p1',
                  'code': 'medium',
                  'name': 'Sedang',
                  'sort_order': 2,
                  'created_at': '2026-12-09T17:41:21Z',
                },
              ],
            }));

    final priorities =
        await IncidentRemoteDataSourceImpl(client).getPriorities();

    expect(priorities.single.code, 'medium');
  });

  test('pullUrgentIncidents accepts the paginated envelope', () async {
    final client = _MockApiClient();
    when(() => client.get<dynamic>('/api/v1/incidents/urgent'))
        .thenAnswer((_) async => _response('/api/v1/incidents/urgent', {
              'data': <dynamic>[],
            }));

    final incidents =
        await IncidentRemoteDataSourceImpl(client).pullUrgentIncidents();

    expect(incidents, isEmpty);
  });

  test('getMyIncidents accepts the paginated envelope', () async {
    final client = _MockApiClient();
    when(() => client.get<dynamic>('/api/v1/incidents', queryParameters: {}))
        .thenAnswer((_) async => _response('/api/v1/incidents', {
              'data': <dynamic>[],
            }));

    final incidents =
        await IncidentRemoteDataSourceImpl(client).getMyIncidents('user-1');

    expect(incidents, isEmpty);
  });

  test('getMyIncidents sends the date range as query parameters', () async {
    final client = _MockApiClient();
    when(() => client.get<dynamic>('/api/v1/incidents', queryParameters: {
          'from': '2026-12-01',
          'to': '2026-12-10',
        })).thenAnswer((_) async => _response('/api/v1/incidents', {
              'data': <dynamic>[],
            }));

    await IncidentRemoteDataSourceImpl(client).getMyIncidents(
      'user-1',
      from: DateTime(2026, 12, 1),
      to: DateTime(2026, 12, 10),
    );

    verify(() => client.get<dynamic>('/api/v1/incidents', queryParameters: {
          'from': '2026-12-01',
          'to': '2026-12-10',
        })).called(1);
  });
}
