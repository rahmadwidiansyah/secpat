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
    final firstPendingId = checkpoints
        .where((cp) => !doneCheckpointIds.contains(cp.checkpointId))
        .map((cp) => cp.checkpointId)
        .firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Text(
            'Daftar checkpoint',
            style: TextStyle(
              color: glass.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
        for (final (index, cp) in checkpoints.indexed) ...[
          _CheckpointRow(
            index: index + 1,
            checkpoint: cp,
            done: doneCheckpointIds.contains(cp.checkpointId),
            isNext: cp.checkpointId == firstPendingId,
            photoPath: photoByCheckpoint[cp.checkpointId],
            onScan: enabled ? () => onScan(cp) : null,
          ),
          if (cp != checkpoints.last) const SizedBox(height: 4),
        ],
      ],
    );
  }
}

class _CheckpointRow extends StatelessWidget {
  const _CheckpointRow({
    required this.index,
    required this.checkpoint,
    required this.done,
    required this.isNext,
    required this.photoPath,
    required this.onScan,
  });

  final int index;
  final RouteCheckpoint checkpoint;
  final bool done;
  final bool isNext;
  final String? photoPath;
  final VoidCallback? onScan;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final titleColor = done ? glass.textMuted : glass.textPrimary;
    final secondaryColor = done ? glass.textMuted : glass.textSecondary;
    final borderColor = isNext ? glass.accentBorder : glass.border;
    final backgroundColor = isNext ? glass.accentSoft : null;

    return GlassCard(
      padding: EdgeInsets.zero,
      child: Material(
        color: backgroundColor ?? Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onScan,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: isNext ? Border.all(color: borderColor) : null,
            ),
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: done ? glass.successBg : glass.accentSoft,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: done ? glass.successBorder : glass.accentBorder,
                    ),
                  ),
                  child: done
                      ? Icon(Icons.check, size: 14, color: glass.success)
                      : Text(
                          '$index',
                          style: TextStyle(
                            color: glass.accentText,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        checkpoint.displayName,
                        style: TextStyle(
                          color: titleColor,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (!checkpoint.isRequired)
                        Text(
                          'Opsional',
                          style: TextStyle(
                            color: secondaryColor,
                            fontSize: 10.5,
                          ),
                        ),
                    ],
                  ),
                ),
                if (photoPath != null) ...[
                  _PhotoThumb(path: photoPath!),
                  const SizedBox(width: 4),
                ],
                Icon(
                  Icons.qr_code_scanner,
                  size: 20,
                  color: onScan == null ? glass.textMuted : glass.accentText,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoThumb extends StatelessWidget {
  const _PhotoThumb({required this.path});
  final String path;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final file = File(path);
    if (!file.existsSync()) return const SizedBox.shrink();
    return GestureDetector(
      onTap: () =>
          showPhotoFilePreview(context, path: path, title: 'Foto checkpoint'),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Image.file(
          file,
          width: 34,
          height: 34,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            width: 34,
            height: 34,
            color: glass.input,
            child: Icon(
              Icons.broken_image_outlined,
              size: 16,
              color: glass.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
