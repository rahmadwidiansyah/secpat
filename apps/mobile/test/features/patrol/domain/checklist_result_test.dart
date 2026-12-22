import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/checklist_item.dart';

void main() {
  test('temuan terbuka tidak membawa field penyelesaian', () {
    const result = ChecklistResult(
      itemKey: 'pintu',
      label: 'Kondisi pintu',
      result: 'fail',
      note: 'Kunci rusak',
      findingId: 'finding-1',
      urgency: 'low',
      handlingStatus: 'open',
      resolutionNote: 'Sisa input lama',
    );

    final json = result.toJson();
    expect(json['handling_status'], 'open');
    expect(json.containsKey('resolution_note'), isFalse);
    expect(json.containsKey('resolution_photo_media_ids'), isFalse);
  });

  test('temuan selesai membawa catatan penyelesaian', () {
    const result = ChecklistResult(
      itemKey: 'pintu',
      label: 'Kondisi pintu',
      result: 'fail',
      note: 'Kunci rusak',
      findingId: 'finding-1',
      urgency: 'low',
      handlingStatus: 'resolved',
      resolutionNote: 'Kunci diganti',
      resolutionPhotoMediaIds: ['media-2'],
    );

    final json = result.toJson();
    expect(json['resolution_note'], 'Kunci diganti');
    expect(json['resolution_photo_media_ids'], ['media-2']);
  });
}
