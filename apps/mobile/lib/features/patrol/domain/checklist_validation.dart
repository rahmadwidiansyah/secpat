import 'entities/checklist_item.dart';

/// Returns user-facing errors for a checklist draft.
///
/// Required items must be answered explicitly and a finding must carry a note.
/// Empty means the draft can be saved.
List<String> validateChecklistAnswers({
  required List<ChecklistItem> items,
  required Map<String, String> results,
  required Map<String, String> notes,
}) {
  final errors = <String>[];
  for (final item in items) {
    final result = results[item.itemKey];
    if (result == null || result.isEmpty) {
      if (item.isRequired) errors.add('${item.label} wajib diisi.');
      continue;
    }
    if (result == 'fail' && (notes[item.itemKey] ?? '').trim().isEmpty) {
      errors.add('Catatan temuan untuk ${item.label} wajib diisi.');
    }
  }
  return errors;
}
