import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/photo_preview.dart';
import '../../../patrol/domain/entities/route_checkpoint.dart';

/// Ordered checkpoint list for the active round with done/required markers and
/// a scan action per row.
class CheckpointTimeline extends StatelessWidget {
  const CheckpointTimeline({
    super.key,
    required this.checkpoints,
    required this.doneCheckpointIds,
    required this.onScan,
    required this.enabled,
    this.photoByCheckpoint = const {},
  });

  final List<RouteCheckpoint> checkpoints;
  final Set<String> doneCheckpointIds;

  /// Captured photo (or selfie) per checkpoint, shown as a tappable thumbnail.
  final Map<String, String> photoByCheckpoint;
  final ValueChanged<RouteCheckpoint> onScan;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final ordered = [...checkpoints]
      ..sort((a, b) => a.sequenceOrder.compareTo(b.sequenceOrder));

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Checkpoint putaran ini',
            style: TextStyle(
              color: glass.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          for (final rc in ordered)
            _CheckpointRow(
              checkpoint: rc,
              done: doneCheckpointIds.contains(rc.checkpointId),
              photoPath: photoByCheckpoint[rc.checkpointId],
              onScan: () => onScan(rc),
              enabled: enabled,
            ),
        ],
      ),
    );
  }
}

class _CheckpointRow extends StatelessWidget {
  const _CheckpointRow({
    required this.checkpoint,
    required this.done,
    required this.onScan,
    required this.enabled,
    this.photoPath,
  });

  final RouteCheckpoint checkpoint;
  final bool done;
  final String? photoPath;
  final VoidCallback onScan;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final name =
        checkpoint.checkpointName ?? checkpoint.checkpointCode ?? 'Checkpoint';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 16,
            color: done ? glass.success : glass.textMuted,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              name,
              style: TextStyle(
                color: glass.textPrimary,
                fontSize: 12,
                fontWeight: done ? FontWeight.w500 : FontWeight.w600,
              ),
            ),
          ),
          if (checkpoint.isRequired)
            Container(
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: glass.input,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: glass.border),
              ),
              child: Text(
                'Wajib',
                style: TextStyle(color: glass.textMuted, fontSize: 9),
              ),
            ),
          if (photoPath != null)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: GestureDetector(
                onTap: () => showPhotoFilePreview(
                  context,
                  path: photoPath!,
                  title: 'Foto $name',
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.file(
                    File(photoPath!),
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(
                      Icons.broken_image_outlined,
                      size: 18,
                      color: glass.textMuted,
                    ),
                  ),
                ),
              ),
            ),
          IconButton(
            tooltip: 'Scan $name',
            onPressed: enabled && !done ? onScan : null,
            icon: const Icon(Icons.qr_code_scanner, size: 17),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}
