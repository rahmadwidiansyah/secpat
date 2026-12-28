import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/incident/data/models/incident_detail.dart';

void main() {
  test('memetakan actions, aktor, dan lampiran', () {
    final detail = IncidentDetail.fromJson({
      'id': 'i1',
      'title': 'T',
      'status': 'acknowledged',
      'reporter_user_id': 'g1',
      'priority': {'code': 'urgent'},
      'actions': [
        {
          'id': 'a1',
          'action_type': 'note',
          'note': 'Sudah dicek',
          'occurred_at': '2026-12-12T03:00:00Z',
          'actor': {'name': 'Supervisor'},
          'media': [
            {'id': 'm1'},
          ],
        },
      ],
      'attachments': [
        {'id': 'x'},
        {
          'id': 'y',
          'media': {
            'id': 'm2',
            'mime_type': 'image/jpeg',
            'download_path': '/api/v1/evidences/m2/download',
          },
        },
      ],
    });

    expect(detail.actions.single.actorName, 'Supervisor');
    expect(detail.actions.single.note, 'Sudah dicek');
    expect(detail.actions.single.mediaCount, 1);
    expect(detail.actions.single.occurredAt, DateTime.utc(2026, 12, 12, 3));
    expect(detail.attachmentCount, 2);
    expect(detail.attachments, hasLength(2));
    expect(detail.attachments.last.downloadPath, '/api/v1/evidences/m2/download');
    expect(detail.attachments.last.isImage, isTrue);
    expect(detail.actions.single.media.single.id, 'm1');
    expect(detail.isUrgent, isTrue);
    expect(detail.incident.id, 'i1');
  });

  test('respons tanpa actions atau lampiran menjadi daftar kosong', () {
    final detail = IncidentDetail.fromJson({'id': 'i1', 'title': 'T'});

    expect(detail.actions, isEmpty);
    expect(detail.attachmentCount, 0);
    expect(detail.isUrgent, isFalse);
  });

  test('memetakan nama pelapor dari relasi reporter', () {
    final detail = IncidentDetail.fromJson({
      'id': 'i1',
      'title': 'T',
      'reporter_user_id': 'g1',
      'reporter': {'name': 'Budi Santoso'},
    });

    expect(detail.incident.reporterName, 'Budi Santoso');
  });
}
