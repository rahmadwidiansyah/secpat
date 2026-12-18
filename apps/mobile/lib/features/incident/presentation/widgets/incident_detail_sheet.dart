import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../data/models/incident_detail.dart';
import 'authenticated_media_image.dart';
import 'incident_status_pill.dart';

/// Read-only incident detail. Guards can only acknowledge an urgent incident;
/// follow-up, notes, and resolution belong to supervisors.
class IncidentDetailSheet extends StatelessWidget {
  const IncidentDetailSheet({
    super.key,
    required this.detail,
    this.onAcknowledge,
    this.onClose,
  });

  final IncidentDetail detail;
  final VoidCallback? onAcknowledge;
  final VoidCallback? onClose;

  void _openMedia(BuildContext context, IncidentMediaView media) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                child: Center(
                  child: AuthenticatedMediaImage(
                    path: media.downloadPath,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: SafeArea(
                child: IconButton(
                  tooltip: 'Tutup',
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.of(dialogContext).pop(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final incident = detail.incident;
    final canAcknowledge = detail.canAcknowledge;
    final acknowledgementState = incident.acknowledgementState;
    final acknowledgementPending = canAcknowledge &&
        acknowledgementState != 'syncing' &&
        acknowledgementState != 'acknowledged' &&
        acknowledgementState != 'rejected';
    final acknowledgementLabel = switch (acknowledgementState) {
      'syncing' => 'Konfirmasi menunggu sinkronisasi',
      'acknowledged' => 'Sudah dikonfirmasi',
      'rejected' => 'Konfirmasi ditolak',
      _ => canAcknowledge
          ? 'Perlu konfirmasi'
          : 'Bukan penerima · hanya dapat melihat',
    };
    final acknowledgementColor = switch (acknowledgementState) {
      'acknowledged' => glass.success,
      'rejected' => glass.danger,
      'syncing' => glass.warning,
      _ => canAcknowledge ? glass.warning : glass.textSecondary,
    };

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    incident.reportNumber ?? incident.id,
                    style: TextStyle(
                      color: glass.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (onClose != null)
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: onClose,
                    icon: const Icon(Icons.close, size: 18),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            Text(
              incident.title,
              style: TextStyle(
                color: glass.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: [
                IncidentStatusPill(
                  status: incident.status,
                  fontSize: 10.5,
                ),
                if (detail.isUrgent)
                  _Chip(label: 'DARURAT', color: glass.danger),
                if (detail.attachmentCount > 0)
                  _Chip(
                    label: '${detail.attachmentCount} lampiran',
                    color: glass.textSecondary,
                  ),
                _Chip(
                  label: acknowledgementLabel,
                  color: acknowledgementColor,
                ),
              ],
            ),
            if (detail.fromCache) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: glass.warning.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: glass.warning.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  'Menampilkan data yang tersimpan. Kronologi dan foto butuh koneksi.',
                  style: TextStyle(color: glass.textSecondary, fontSize: 11),
                ),
              ),
            ],
            const SizedBox(height: 10),
            if (incident.description.isNotEmpty)
              Text(
                incident.description,
                style: TextStyle(color: glass.textSecondary, fontSize: 12.5),
              ),
            if (detail.attachments.isNotEmpty) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(Icons.photo_library_outlined,
                      size: 16, color: glass.textMuted),
                  const SizedBox(width: 6),
                  Text(
                    'Dokumentasi (${detail.attachments.length})',
                    style: TextStyle(
                      color: glass.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final media in detail.attachments)
                    GestureDetector(
                      onTap: () => _openMedia(context, media),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: AuthenticatedMediaImage(
                          path: media.isImage ? media.downloadPath : null,
                          width: 76,
                          height: 76,
                        ),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(Icons.history, size: 16, color: glass.textMuted),
                const SizedBox(width: 6),
                Text(
                  'Kronologi',
                  style: TextStyle(
                    color: glass.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (detail.actions.isEmpty)
              Text(
                'Belum ada tindak lanjut.',
                style: TextStyle(color: glass.textMuted, fontSize: 12),
              )
            else
              for (final action in detail.actions)
                GlassCard(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        action.type == 'acknowledge'
                            ? Icons.visibility_outlined
                            : Icons.note_alt_outlined,
                        size: 15,
                        color: glass.accentText,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              action.note?.isNotEmpty == true
                                  ? action.note!
                                  : action.type,
                              style: TextStyle(
                                color: glass.textPrimary,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              [
                                if (action.actorName != null) action.actorName!,
                                if (action.occurredAt != null)
                                  _time(action.occurredAt!),
                                if (action.mediaCount > 0)
                                  '${action.mediaCount} foto',
                              ].join(' · '),
                              style: TextStyle(
                                color: glass.textMuted,
                                fontSize: 10,
                              ),
                            ),
                            if (action.media.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 4,
                                runSpacing: 4,
                                children: [
                                  for (final media in action.media)
                                    GestureDetector(
                                      onTap: () => _openMedia(context, media),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(6),
                                        child: AuthenticatedMediaImage(
                                          path:
                                              media.isImage ? media.downloadPath : null,
                                          width: 52,
                                          height: 52,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            const SizedBox(height: 8),
            Text(
              'Tindak lanjut ditangani supervisor.',
              style: TextStyle(color: glass.textMuted, fontSize: 11),
            ),
            if (acknowledgementPending) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onAcknowledge,
                  child: const Text('Akui insiden'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _time(DateTime at) {
    final local = at.toLocal();
    return '${local.day}/${local.month} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
