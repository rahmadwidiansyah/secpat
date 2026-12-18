import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/incident/data/models/incident_detail.dart';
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

  test('getIncidentDetail unwraps the {data: {...}} envelope', () async {
    final client = _MockApiClient();
    when(() => client.get<dynamic>('/api/v1/incidents/i1'))
        .thenAnswer((_) async => _response('/api/v1/incidents/i1', {
              'data': {
                'id': 'i1',
                'title': 'Kebakaran panel listrik',
                'status': 'submitted',
                'attachments': [
                  {
                    'id': 'att1',
                    'media': {
                      'id': 'm1',
                      'mime_type': 'image/jpeg',
                      'download_path': '/api/v1/evidences/m1/download',
                    },
                  },
                ],
              },
            }));

    final detail =
        await IncidentRemoteDataSourceImpl(client).getIncidentDetail('i1');

    expect(detail.incident.id, 'i1');
    expect(detail.incident.title, 'Kebakaran panel listrik');
    expect(
      detail.attachments.single.downloadPath,
      '/api/v1/evidences/m1/download',
    );
  });

  test('getMyIncidents memetakan ringkasan penerima dan can_acknowledge',
      () async {
    final client = _MockApiClient();
    when(() => client.get<dynamic>('/api/v1/incidents', queryParameters: {}))
        .thenAnswer((_) async => _response('/api/v1/incidents', {
              'data': [
                {
                  'id': 'i1',
                  'title': 'Atap bocor',
                  'status': 'submitted',
                  'reporter_user_id': 'u1',
                  'recipients_total': 2,
                  'recipients_acknowledged': 1,
                  'can_acknowledge': true,
                  'my_acknowledged_at': null,
                },
              ],
            }));

    final incidents =
        await IncidentRemoteDataSourceImpl(client).getMyIncidents('user-1');

    expect(incidents.single.recipientsTotal, 2);
    expect(incidents.single.recipientsAcknowledged, 1);
    expect(incidents.single.canAcknowledge, isTrue);
  });

  test('getIncidentDetail memetakan created_at kronologi dan can_acknowledge',
      () async {
    final client = _MockApiClient();
    when(() => client.get<dynamic>('/api/v1/incidents/i1'))
        .thenAnswer((_) async => _response('/api/v1/incidents/i1', {
              'data': {
                'id': 'i1',
                'title': 'Atap bocor',
                'status': 'submitted',
                'priority': {'id': 'p1', 'code': 'urgent'},
                'can_acknowledge': true,
                'actions': [
                  {
                    'id': 'a1',
                    'action_type': 'status_changed',
                    'note': 'Sedang ditangani',
                    'created_at': '2026-12-17T06:31:46+00:00',
                    'actor': {'name': 'Supervisor'},
                  },
                ],
              },
            }));

    final detail =
        await IncidentRemoteDataSourceImpl(client).getIncidentDetail('i1');

    expect(detail.canAcknowledge, isTrue);
    expect(detail.isUrgent, isTrue);
    expect(detail.actions.single.occurredAt, DateTime.utc(2026, 12, 17, 6, 31, 46));
    expect(detail.actions.single.note, 'Sedang ditangani');
  });

  test('IncidentActionView membaca occurred_at lebih dulu lalu created_at',
      () {
    final withOccurred = IncidentActionView.fromJson({
      'id': 'a1',
      'occurred_at': '2026-12-01T01:00:00Z',
      'created_at': '2026-12-02T01:00:00Z',
    });
    final withCreated = IncidentActionView.fromJson({
      'id': 'a2',
      'created_at': '2026-12-02T01:00:00Z',
    });

    expect(withOccurred.occurredAt, DateTime.utc(2026, 12, 1, 1));
    expect(withCreated.occurredAt, DateTime.utc(2026, 12, 2, 1));
  });

  test('getIncidentDetail meneruskan error server sebagai request exception',
      () async {
    final client = _MockApiClient();
    when(() => client.get<dynamic>('/api/v1/incidents/i1')).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/api/v1/incidents/i1'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/api/v1/incidents/i1'),
          statusCode: 403,
        ),
      ),
    );

    await expectLater(
      IncidentRemoteDataSourceImpl(client).getIncidentDetail('i1'),
      throwsA(isA<IncidentDetailRequestException>()),
    );
  });

  test('getIncidentDetail membiarkan gangguan jaringan apa adanya', () async {
    final client = _MockApiClient();
    when(() => client.get<dynamic>('/api/v1/incidents/i1')).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/api/v1/incidents/i1'),
        type: DioExceptionType.connectionError,
        error: const SocketException('offline'),
      ),
    );

    await expectLater(
      IncidentRemoteDataSourceImpl(client).getIncidentDetail('i1'),
      throwsA(isA<DioException>()),
    );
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
