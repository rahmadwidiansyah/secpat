import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/role_label.dart';
import '../../../../core/emergency/sos_action.dart';
import '../../../presence/presentation/presence_control_style.dart';

/// Navigation drawer. Legacy screens open as pushed routes so their own
/// Scaffold/PageHeader keeps working; they are not tabs.
class MainDrawer extends StatelessWidget {
  const MainDrawer({
    super.key,
    required this.name,
    required this.role,
    required this.onClose,
    required this.onOpenLegacy,
    this.onOpenPage,
    this.onDuty = false,
    this.onToggleOnDuty,
  });

  final String name;
  final String role;
  final VoidCallback onClose;
  final ValueChanged<int> onOpenLegacy;
  final ValueChanged<String>? onOpenPage;
  final bool onDuty;
  final VoidCallback? onToggleOnDuty;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final presenceStyle = presenceControlStyle(glass, siaga: onDuty);

    void close() => Navigator.of(context).maybePop();

    Widget entry(
      IconData icon,
      String label, {
      required VoidCallback onTap,
      Color? color,
    }) =>
        ListTile(
          dense: true,
          leading: Icon(icon, size: 19, color: color ?? glass.textSecondary),
          title: Text(
            label,
            style: TextStyle(
              color: color ?? glass.textPrimary,
              fontSize: 13,
            ),
          ),
          onTap: () {
            close();
            onTap();
          },
        );

    return Drawer(
      backgroundColor: glass.sheet,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: glass.accentSoft,
                      shape: BoxShape.circle,
                      border: Border.all(color: glass.accentBorder),
                    ),
                    child: Image.asset(
                      'assets/icons/tvri_logo.png',
                      width: 26,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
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
                        Text(
                          accountRoleLabel(role),
                          style: TextStyle(color: glass.textMuted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Divider(color: glass.border, height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
              child: Row(
                children: [
                  Icon(
                    onDuty ? Icons.wifi_tethering : Icons.wifi_tethering_off,
                    size: 18,
                    color: presenceStyle.icon,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Siaga',
                          style: TextStyle(
                            color: glass.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          onDuty
                              ? 'Online - bisa menerima tugas & SOS'
                              : 'Tidak siaga - hanya lihat jadwal',
                          style: TextStyle(
                            color: glass.textSecondary,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  RepaintBoundary(
                    child: Switch(
                      value: onDuty,
                      onChanged: onToggleOnDuty == null
                          ? null
                          : (_) => onToggleOnDuty!(),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      thumbColor: WidgetStatePropertyAll(presenceStyle.icon),
                      trackColor: WidgetStatePropertyAll(presenceStyle.track),
                      trackOutlineColor:
                          WidgetStatePropertyAll(presenceStyle.border),
                    ),
                  ),
                ],
              ),
            ),
            Divider(color: glass.border, height: 1),
            const SizedBox(height: 4),
            entry(Icons.task_alt, 'Jadwal & Tugas',
                onTap: () => onOpenPage?.call('Jadwal & Tugas')),
            entry(Icons.report_outlined, 'Semua Laporan Insiden',
                onTap: () => onOpenLegacy(1)),
            entry(Icons.location_city_outlined, 'Zona & Posko',
                onTap: () => onOpenPage?.call('Zona & Posko')),
            entry(Icons.notifications_outlined, 'Notifikasi',
                onTap: () => onOpenPage?.call('Notifikasi')),
            entry(Icons.inbox_outlined, 'Inbox Darurat',
                onTap: () => onOpenLegacy(2)),
            entry(Icons.insights_outlined, 'Rekap Kinerja',
                onTap: () => onOpenPage?.call('Rekap Kinerja')),
            entry(Icons.flag_outlined, 'Target & Pencapaian',
                onTap: () => onOpenPage?.call('Target & Pencapaian')),
            entry(Icons.face_outlined, 'Profil & Verifikasi Wajah',
                onTap: () => onOpenLegacy(3)),
            Divider(color: glass.border, height: 16),
            entry(
              Icons.sos_outlined,
              'Panggil Posko (SOS)',
              color: glass.danger,
              onTap: () => showSosAction(context),
            ),
            entry(Icons.sync_outlined, 'Status Sinkronisasi',
                onTap: () => onOpenPage?.call('Status Sinkronisasi')),
          ],
        ),
      ),
    );
  }
}
