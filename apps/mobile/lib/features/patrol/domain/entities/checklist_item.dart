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
///
/// A `fail` row doubles as a light finding: [findingId] is the client finding
/// UUID used for idempotent sync, and the remaining finding fields describe
/// urgency, handling and optional evidence.
class ChecklistResult extends Equatable {
  final String itemKey;
  final String label;
  final String result;
  final String? note;
  final String? findingId;
  final String? urgency;
  final String handlingStatus;
  final String? resolutionNote;
  final List<CapturedPhoto> photos;
  final List<CapturedPhoto> resolutionPhotos;
  final List<String> photoMediaIds;
  final List<String> resolutionPhotoMediaIds;

  const ChecklistResult({
    required this.itemKey,
    required this.label,
    required this.result,
    this.note,
    this.findingId,
    this.urgency,
    this.handlingStatus = 'open',
    this.resolutionNote,
    this.photos = const [],
    this.resolutionPhotos = const [],
    this.photoMediaIds = const [],
    this.resolutionPhotoMediaIds = const [],
  });

  Map<String, dynamic> toJson() => {
        'item_key': itemKey,
        'label': label,
        'result': result,
        if (note != null && note!.isNotEmpty) 'note': note,
        if (findingId != null) 'finding_id': findingId,
        if (urgency != null) 'urgency': urgency,
        if (findingId != null) 'handling_status': handlingStatus,
        if (handlingStatus == 'resolved' &&
            resolutionNote != null &&
            resolutionNote!.isNotEmpty)
          'resolution_note': resolutionNote,
        if (photoMediaIds.isNotEmpty) 'photo_media_ids': photoMediaIds,
        if (handlingStatus == 'resolved' && resolutionPhotoMediaIds.isNotEmpty)
          'resolution_photo_media_ids': resolutionPhotoMediaIds,
      };

  ChecklistResult copyWith({
    String? findingId,
    List<String>? photoMediaIds,
    List<String>? resolutionPhotoMediaIds,
  }) {
    return ChecklistResult(
      itemKey: itemKey,
      label: label,
      result: result,
      note: note,
      findingId: findingId ?? this.findingId,
      urgency: urgency,
      handlingStatus: handlingStatus,
      resolutionNote: resolutionNote,
      photos: photos,
      resolutionPhotos: resolutionPhotos,
      photoMediaIds: photoMediaIds ?? this.photoMediaIds,
      resolutionPhotoMediaIds:
          resolutionPhotoMediaIds ?? this.resolutionPhotoMediaIds,
    );
  }

  @override
  List<Object?> get props => [
        itemKey,
        label,
        result,
        note,
        findingId,
        urgency,
        handlingStatus,
        resolutionNote,
        photos,
        resolutionPhotos,
        photoMediaIds,
        resolutionPhotoMediaIds,
      ];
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
