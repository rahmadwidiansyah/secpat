import 'package:equatable/equatable.dart';

class ChecklistItem extends Equatable {
  final String id;
  final String checkpointId;
  final String itemKey;
  final String label;
  final String? description;
  final bool isRequired;
  final int sortOrder;

  const ChecklistItem({
    required this.id,
    required this.checkpointId,
    required this.itemKey,
    required this.label,
    this.description,
    required this.isRequired,
    required this.sortOrder,
  });

  @override
  List<Object?> get props =>
      [id, checkpointId, itemKey, label, description, isRequired, sortOrder];
}

/// One result row submitted with a checklist event.
class ChecklistResult extends Equatable {
  final String itemKey;
  final String label;
  final String result;
  final String? note;

  const ChecklistResult({
    required this.itemKey,
    required this.label,
    required this.result,
    this.note,
  });

  Map<String, dynamic> toJson() => {
        'item_key': itemKey,
        'label': label,
        'result': result,
        if (note != null && note!.isNotEmpty) 'note': note,
      };

  @override
  List<Object?> get props => [itemKey, label, result, note];
}

/// A compressed photo captured from the checkpoint camera.
class CapturedPhoto extends Equatable {
  final String path;
  final String sha256;
  final int fileSize;

  const CapturedPhoto({
    required this.path,
    required this.sha256,
    required this.fileSize,
  });

  @override
  List<Object?> get props => [path, sha256, fileSize];
}
