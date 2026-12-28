import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/role_label.dart';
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
    required this.presenceOnline,
    this.checkpointLabel,
    required this.urgentCount,
    this.onUrgentTap,
    required this.onOpenDrawer,
    required this.onSyncTap,
    this.dutyStatusLabel,
    this.patrolStatusLabel,
    this.userId,
    this.syncIndicator = SyncIndicator.synced,
  });

  final String name;
  final String role;
  final bool presenceOnline;
  final String? dutyStatusLabel;
  final String? patrolStatusLabel;
  final String? checkpointLabel;
  final int urgentCount;
  final VoidCallback? onUrgentTap;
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
                Wrap(
                  spacing: 6,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      accountRoleLabel(role),
                      style: TextStyle(color: glass.textMuted, fontSize: 10.5),
                    ),
                    _HeaderBadge(
                      label: presenceOnline ? 'Online' : 'Offline',
                      color: presenceOnline ? glass.success : glass.textMuted,
                      background: presenceOnline ? glass.successBg : glass.input,
                      border: presenceOnline ? glass.successBorder : glass.border,
                    ),
                    if (dutyStatusLabel != null)
                      _HeaderBadge(
                        label: dutyStatusLabel!,
                        color: glass.accentText,
                        background: glass.accentSoft,
                        border: glass.accentBorder,
                      ),
                    if (patrolStatusLabel != null)
                      _HeaderBadge(
                        label: patrolStatusLabel!,
                        color: glass.warning,
                        background: glass.warningBg,
                        border: glass.warningBorder,
                      ),
                    if (checkpointLabel != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.route_outlined,
                            size: 11,
                            color: glass.textMuted,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            checkpointLabel!,
                            style: TextStyle(
                              color: glass.textMuted,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
          _SyncButton(indicator: syncIndicator, onTap: onSyncTap, glass: glass),
          if (urgentCount > 0)
            Tooltip(
              message: 'Lihat laporan darurat',
              child: InkWell(
                key: const ValueKey('header-urgent-badge'),
                onTap: onUrgentTap,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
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
              ),
            ),
        ],
      ),
    );
  }
}

class _HeaderBadge extends StatelessWidget {
  const _HeaderBadge({
    required this.label,
    required this.color,
    required this.background,
    required this.border,
  });

  final String label;
  final Color color;
  final Color background;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
        ),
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
