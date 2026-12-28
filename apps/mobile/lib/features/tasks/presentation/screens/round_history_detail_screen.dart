import 'dart:io';

import 'package:flutter/material.dart';
import 'package:secpat_mobile/core/utils/indonesian_date.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/core/widgets/glass_card.dart';
import 'package:secpat_mobile/core/widgets/page_header.dart';
import 'package:secpat_mobile/core/widgets/photo_preview.dart';

import '../../domain/task_history.dart';

/// Checkpoints of one past round with their photo evidence, previewable.
class RoundHistoryDetailScreen extends StatefulWidget {
  const RoundHistoryDetailScreen({
    super.key,
    required this.round,
    required this.loadCheckpoints,
  });

  final RoundHistoryEntry round;
  final Future<List<RoundCheckpointEntry>> Function(String sessionId)
  loadCheckpoints;

  @override
  State<RoundHistoryDetailScreen> createState() =>
      _RoundHistoryDetailScreenState();
}

class _RoundHistoryDetailScreenState extends State<RoundHistoryDetailScreen> {
  late final Future<List<RoundCheckpointEntry>> _checkpoints;

  @override
  void initState() {
    super.initState();
    _checkpoints = widget.loadCheckpoints(widget.round.sessionId);
  }

  Future<void> _preview(String path, String title) async {
    try {
      final bytes = await File(path).readAsBytes();
      if (!mounted) return;
      await showPhotoPreview(context, bytes: bytes, title: title);
    } catch (_) {
      // File sementara bisa sudah terhapus; pratinjau tidak boleh memblokir.
    }
  }

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final round = widget.round;
    final when = round.startedAt ?? round.completedAt;

    return Scaffold(
      backgroundColor: glass.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(
              title: 'Detail Putaran',
              subtitle:
                  '${round.routeName} · ${when == null ? '-' : formatIndonesianDate(when.toLocal(), pattern: 'dd MMM yyyy, HH:mm')}',
            ),
            Expanded(
              child: FutureBuilder<List<RoundCheckpointEntry>>(
                future: _checkpoints,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final entries =
                      snapshot.data ?? const <RoundCheckpointEntry>[];
                  if (entries.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Belum ada checkpoint tercatat pada putaran ini.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: glass.textMuted),
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) => _CheckpointRow(
                      entry: entries[index],
                      onPreview: _preview,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckpointRow extends StatelessWidget {
  const _CheckpointRow({required this.entry, required this.onPreview});

  final RoundCheckpointEntry entry;
  final Future<void> Function(String path, String title) onPreview;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle, size: 16, color: glass.success),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  entry.checkpointName,
                  style: TextStyle(
                    color: glass.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              Text(
                entry.checkpointCode,
                style: TextStyle(color: glass.textMuted, fontSize: 10.5),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            formatIndonesianDate(entry.occurredAt.toLocal(), pattern: 'dd MMM yyyy, HH:mm:ss'),
            style: TextStyle(color: glass.textMuted, fontSize: 10.5),
          ),
          if ((entry.photoPath ?? entry.selfiePath) != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                if (entry.photoPath != null)
                  _EvidenceThumb(
                    path: entry.photoPath!,
                    label: 'Foto checkpoint',
                    badge: 'Foto',
                    onTap: () => onPreview(entry.photoPath!, 'Foto checkpoint'),
                  ),
                if (entry.photoPath != null && entry.selfiePath != null)
                  const SizedBox(width: 8),
                if (entry.selfiePath != null)
                  _EvidenceThumb(
                    path: entry.selfiePath!,
                    label: 'Selfie petugas',
                    badge: 'Selfie',
                    onTap: () => onPreview(entry.selfiePath!, 'Selfie petugas'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _EvidenceThumb extends StatelessWidget {
  const _EvidenceThumb({
    required this.path,
    required this.label,
    required this.badge,
    required this.onTap,
  });

  final String path;
  final String label;
  final String badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                File(path),
                width: 64,
                height: 64,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 64,
                  height: 64,
                  color: glass.input,
                  child: Icon(
                    Icons.broken_image_outlined,
                    size: 20,
                    color: glass.textMuted,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 4,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(color: Colors.white, fontSize: 9),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
