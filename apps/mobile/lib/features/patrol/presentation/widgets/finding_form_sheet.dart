import 'package:flutter/material.dart';
import 'package:secpat_mobile/core/navigation/slide_page_route.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/checklist_item.dart';
import 'package:secpat_mobile/features/patrol/presentation/widgets/checkpoint_camera_screen.dart';

/// User input for a manual patrol finding.
class FindingDraft {
  final String note;
  final String urgency;
  final String handlingStatus;
  final String? resolutionNote;
  final List<CapturedPhoto> photos;
  final List<CapturedPhoto> resolutionPhotos;

  const FindingDraft({
    required this.note,
    required this.urgency,
    required this.handlingStatus,
    this.resolutionNote,
    this.photos = const [],
    this.resolutionPhotos = const [],
  });
}

const findingUrgencyLabels = <String, String>{
  'low': 'Rendah',
  'medium': 'Sedang',
  'high': 'Tinggi',
  'urgent': 'Darurat',
};

/// Urgency option chip; `urgent` stands out in the danger palette.
class FindingUrgencyChip extends StatelessWidget {
  const FindingUrgencyChip({
    super.key,
    required this.urgency,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String urgency;
  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final urgent = urgency == 'urgent';
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      selectedColor: urgent ? glass.dangerBg : null,
      side: urgent ? BorderSide(color: glass.dangerBorder) : null,
      labelStyle: urgent
          ? TextStyle(color: glass.danger, fontWeight: FontWeight.w700)
          : null,
      checkmarkColor: urgent ? glass.danger : null,
    );
  }
}

/// Bottom sheet form to record a light finding. Returns null when cancelled.
Future<FindingDraft?> showFindingFormSheet(
  BuildContext context, {
  required String title,
  String? subtitle,
}) {
  final noteController = TextEditingController();
  final resolutionController = TextEditingController();
  final photos = <CapturedPhoto>[];
  final resolutionPhotos = <CapturedPhoto>[];
  var urgency = 'medium';
  var handlingStatus = 'open';
  var errors = <String>[];

  return showModalBottomSheet<FindingDraft>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black54,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final glass = GlassColors.of(sheetContext);

          Future<void> addPhotos({required bool resolution}) async {
            final captured = await Navigator.push<List<CapturedPhoto>>(
              context,
              SlidePageRoute(
                builder: (_) => CheckpointCameraScreen(
                  title: resolution ? 'Foto sesudah' : 'Foto temuan',
                ),
              ),
            );
            if (captured == null || captured.isEmpty) return;
            setSheetState(() {
              if (resolution) {
                resolutionPhotos.addAll(captured);
              } else {
                photos.addAll(captured);
              }
            });
          }

          void save() {
            final note = noteController.text.trim();
            final resolution = resolutionController.text.trim();
            final found = <String>[
              if (note.isEmpty) 'Catatan temuan wajib diisi.',
              if (handlingStatus == 'resolved' && resolution.isEmpty)
                'Catatan penyelesaian wajib diisi.',
            ];
            if (found.isNotEmpty) {
              setSheetState(() => errors = found);
              return;
            }
            Navigator.pop(
              sheetContext,
              FindingDraft(
                note: note,
                urgency: urgency,
                handlingStatus: handlingStatus,
                resolutionNote:
                    handlingStatus == 'resolved' ? resolution : null,
                photos: List.of(photos),
                resolutionPhotos: List.of(resolutionPhotos),
              ),
            );
          }

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: glass.sheet,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                border: Border(top: BorderSide(color: glass.border)),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(sheetContext).size.height * 0.85,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 38,
                      height: 4,
                      margin: const EdgeInsets.only(top: 12),
                      decoration: BoxDecoration(
                        color: glass.textMuted.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: Theme.of(sheetContext).textTheme.titleLarge,
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              style:
                                  Theme.of(sheetContext).textTheme.bodyMedium,
                            ),
                          ],
                        ],
                      ),
                    ),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        children: [
                          TextField(
                            controller: noteController,
                            autofocus: true,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Catatan temuan',
                              hintText: 'Apa yang ditemukan di lapangan?',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Urgensi',
                            style: Theme.of(sheetContext).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            children: [
                              for (final entry in findingUrgencyLabels.entries)
                                FindingUrgencyChip(
                                  urgency: entry.key,
                                  label: entry.value,
                                  selected: urgency == entry.key,
                                  onSelected: (_) =>
                                      setSheetState(() => urgency = entry.key),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Kondisi saat ini',
                            style: Theme.of(sheetContext).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            children: [
                              ChoiceChip(
                                label: const Text('Belum ditangani'),
                                selected: handlingStatus == 'open',
                                onSelected: (_) => setSheetState(
                                  () => handlingStatus = 'open',
                                ),
                              ),
                              ChoiceChip(
                                label: const Text('Sudah ditangani langsung'),
                                selected: handlingStatus == 'resolved',
                                onSelected: (_) => setSheetState(
                                  () => handlingStatus = 'resolved',
                                ),
                              ),
                            ],
                          ),
                          if (handlingStatus == 'resolved') ...[
                            const SizedBox(height: 12),
                            TextField(
                              controller: resolutionController,
                              maxLines: 2,
                              decoration: const InputDecoration(
                                labelText: 'Catatan penyelesaian',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => addPhotos(resolution: false),
                                icon: const Icon(Icons.photo_camera_outlined),
                                label: Text(
                                  photos.isEmpty
                                      ? 'Tambah foto temuan'
                                      : 'Foto temuan (${photos.length})',
                                ),
                              ),
                              if (handlingStatus == 'resolved')
                                OutlinedButton.icon(
                                  onPressed: () => addPhotos(resolution: true),
                                  icon: const Icon(Icons.photo_outlined),
                                  label: Text(
                                    resolutionPhotos.isEmpty
                                        ? 'Tambah foto sesudah'
                                        : 'Foto sesudah (${resolutionPhotos.length})',
                                  ),
                                ),
                            ],
                          ),
                          for (final error in errors)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(
                                error,
                                style: TextStyle(
                                  color: Theme.of(sheetContext)
                                      .colorScheme
                                      .onErrorContainer,
                                ),
                              ),
                            ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: () => Navigator.pop(sheetContext),
                              child: const Text('Batal'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: save,
                              child: const Text('Simpan temuan'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  ).whenComplete(() {
    noteController.dispose();
    resolutionController.dispose();
  });
}
