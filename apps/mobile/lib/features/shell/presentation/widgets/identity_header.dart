import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../incident/presentation/widgets/authenticated_media_image.dart';

/// What the sync affordance should communicate at a glance.
enum SyncIndicator { synced, syncing, pending, failed, offline }

/// Top identity row: who is signed in, duty state, checkpoint progress, urgent
/// count, sync affordance, and the drawer button.
class IdentityHeader extends StatelessWidget {
  const IdentityHeader({
    super.key,
    required this.name,
    required this.role,
    required this.dutyLabel,
    required this.checkpointLabel,
    required this.urgentCount,
    required this.onOpenDrawer,
    required this.onSyncTap,
    this.userId,
    this.syncIndicator = SyncIndicator.synced,
  });

  final String name;
  final String role;
  final String dutyLabel;
  final String checkpointLabel;
  final int urgentCount;
  final VoidCallback onOpenDrawer;
  final VoidCallback onSyncTap;
  final String? userId;
  final SyncIndicator syncIndicator;

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '?';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final isOnDuty = dutyLabel.startsWith('Bertugas');

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 4),
      child: Row(
        children: [
          Tooltip(
            message: 'Buka menu',
            child: GestureDetector(
              onTap: onOpenDrawer,
              child: Container(
                width: 38,
                height: 38,
                padding: const EdgeInsets.all(1.5),
                decoration: BoxDecoration(
                  color: glass.accentSoft,
                  shape: BoxShape.circle,
                  border: Border.all(color: glass.accentBorder),
                ),
                child: ClipOval(
                  child: AuthenticatedMediaImage(
                    path: userId == null
                        ? null
                        : '/api/v1/auth/avatar/$userId',
                    width: 35,
                    height: 35,
                    placeholder: Container(
                      alignment: Alignment.center,
                      color: glass.accentSoft,
                      child: Text(
                        _initials,
                        style: TextStyle(
                          color: glass.accentText,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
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
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: glass.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                Row(
                  children: [
                    Text(
                      role,
                      style: TextStyle(color: glass.textMuted, fontSize: 10.5),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: isOnDuty ? glass.successBg : glass.input,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: isOnDuty ? glass.successBorder : glass.border,
                        ),
                      ),
                      child: Text(
                        dutyLabel,
                        style: TextStyle(
                          color: isOnDuty ? glass.success : glass.textMuted,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.route_outlined,
                      size: 11,
                      color: glass.textMuted,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      checkpointLabel,
                      style: TextStyle(color: glass.textMuted, fontSize: 10),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _SyncButton(indicator: syncIndicator, onTap: onSyncTap, glass: glass),
          if (urgentCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: glass.dangerBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: glass.dangerBorder),
              ),
              child: Text(
                '$urgentCount',
                style: TextStyle(
                  color: glass.danger,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SyncButton extends StatelessWidget {
  const _SyncButton({
    required this.indicator,
    required this.onTap,
    required this.glass,
  });

  final SyncIndicator indicator;
  final VoidCallback onTap;
  final GlassColors glass;

  @override
  Widget build(BuildContext context) {
    final (icon, color, label) = switch (indicator) {
      SyncIndicator.synced => (
        Icons.cloud_done_outlined,
        glass.success,
        'Tersinkron',
      ),
      SyncIndicator.syncing => (Icons.sync, glass.accentText, 'Sedang sinkron'),
      SyncIndicator.pending => (
        Icons.cloud_upload_outlined,
        glass.warning,
        'Menunggu sinkron',
      ),
      SyncIndicator.failed => (
        Icons.sync_problem,
        glass.danger,
        'Sinkron gagal',
      ),
      SyncIndicator.offline => (
        Icons.cloud_off_outlined,
        glass.textMuted,
        'Offline',
      ),
    };

    return IconButton(
      tooltip: '$label. Sinkronkan sekarang',
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(icon, size: 19, color: color),
          if (indicator == SyncIndicator.pending ||
              indicator == SyncIndicator.failed)
            Positioned(
              right: -3,
              top: -3,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: glass.canvas, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
