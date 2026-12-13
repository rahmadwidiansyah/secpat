import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_mode_scope.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/page_header.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';

/// Stand-in for the package version until a build-time value is wired in; no
/// new dependency is added for it.
const String appVersion = '0.1.0';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final themeScope = ThemeModeScope.maybeOf(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: glass.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PageHeader(
              title: 'Pengaturan & Bantuan',
              subtitle: 'Tampilan, data, dan akun',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                children: [
                  GlassCard(
                    padding: EdgeInsets.zero,
                    child: Material(
                      type: MaterialType.transparency,
                      child: SwitchListTile(
                        title: Text(
                          'Mode gelap',
                          style: TextStyle(color: glass.textPrimary),
                        ),
                        value: isDark,
                        onChanged: themeScope == null
                            ? null
                            : (value) => themeScope.onChanged(
                                  value ? ThemeMode.dark : ThemeMode.light,
                                ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  GlassCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.cloud_off_outlined,
                            size: 16, color: glass.warning),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Laporan dan scan tetap tersimpan di perangkat saat offline, lalu dikirim otomatis ketika jaringan kembali.',
                            style: TextStyle(
                              color: glass.textSecondary,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  GlassCard(
                    padding: EdgeInsets.zero,
                    child: Material(
                      type: MaterialType.transparency,
                      child: ListTile(
                        leading: Icon(Icons.logout, color: glass.danger),
                        title: Text(
                          'Keluar',
                          style: TextStyle(color: glass.danger),
                        ),
                        onTap: () => context
                            .read<AuthBloc>()
                            .add(const LogoutRequested()),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'SecPat versi $appVersion',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: glass.textMuted, fontSize: 10.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
