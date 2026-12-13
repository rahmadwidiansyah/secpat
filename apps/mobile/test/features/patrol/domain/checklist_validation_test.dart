import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/patrol/domain/checklist_validation.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/checklist_item.dart';

ChecklistItem item(String key, {bool required = true}) => ChecklistItem(
      id: 'id-$key',
      checkpointId: 'cp-1',
      itemKey: key,
      label: 'Label $key',
      isRequired: required,
      sortOrder: 0,
    );

void main() {
  final items = [item('pintu'), item('lampu', required: false)];

  test('required items must be answered explicitly', () {
    expect(
      validateChecklistAnswers(items: items, results: {}, notes: {}),
      ['Label pintu wajib diisi.'],
    );
  });

  test('optional unanswered items do not block saving', () {
    expect(
      validateChecklistAnswers(
        items: items,
        results: {'pintu': 'pass'},
        notes: {},
      ),
      isEmpty,
    );
  });

  test('a finding requires a note', () {
    expect(
      validateChecklistAnswers(
        items: items,
        results: {'pintu': 'fail'},
        notes: {'pintu': '   '},
      ),
      ['Catatan temuan untuk Label pintu wajib diisi.'],
    );
    expect(
      validateChecklistAnswers(
        items: items,
        results: {'pintu': 'fail'},
        notes: {'pintu': 'Kunci rusak'},
      ),
      isEmpty,
    );
  });

  test('not applicable counts as answered', () {
    expect(
      validateChecklistAnswers(
        items: items,
        results: {'pintu': 'not_applicable'},
        notes: {},
      ),
      isEmpty,
    );
  });
}
