import 'entities/checklist_item.dart';

/// Returns user-facing errors for a checklist draft.
///
/// Required items must be answered explicitly and a finding must carry a note.
/// Empty means the draft can be saved.
List<String> validateChecklistAnswers({
  required List<ChecklistItem> items,
  required Map<String, String> results,
  required Map<String, String> notes,
  Map<String, String> urgencies = const {},
  Map<String, String> handlingStatuses = const {},
  Map<String, String> resolutionNotes = const {},
}) {
  final errors = <String>[];
  for (final item in items) {
    final result = results[item.itemKey];
    if (result == null || result.isEmpty) {
      if (item.isRequired) errors.add('${item.label} wajib diisi.');
      continue;
    }
    if (result != 'fail') continue;

    if ((notes[item.itemKey] ?? '').trim().isEmpty) {
      errors.add('Catatan temuan untuk ${item.label} wajib diisi.');
    }
    if ((urgencies[item.itemKey] ?? '').trim().isEmpty) {
      errors.add('Urgensi temuan untuk ${item.label} wajib dipilih.');
    }
    if (handlingStatuses[item.itemKey] == 'resolved' &&
        (resolutionNotes[item.itemKey] ?? '').trim().isEmpty) {
      errors.add('Catatan penyelesaian untuk ${item.label} wajib diisi.');
    }
  }
  return errors;
}
