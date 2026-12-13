import 'package:secpat_mobile/core/navigation/slide_page_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:secpat_mobile/core/emergency/emergency_call_helper.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/core/theme/app_tokens.dart';
import 'package:secpat_mobile/core/theme/theme_mode_scope.dart';
import 'package:secpat_mobile/core/widgets/glass_card.dart';
import 'package:secpat_mobile/core/widgets/primitives.dart';
import 'package:secpat_mobile/features/auth/domain/entities/user.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:secpat_mobile/features/face_verification/presentation/screens/face_verification_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        final user = state is Authenticated ? state.user : null;
        final themeScope = ThemeModeScope.maybeOf(context);
        final glass = GlassColors.of(context);
        final isDark = Theme.of(context).brightness == Brightness.dark;

        return Scaffold(
          backgroundColor: glass.canvas,
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                _UserHeader(user: user),
                const SizedBox(height: AppSpacing.xl),
                const Eyebrow('Tampilan Aplikasi'),
                GlassCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  onTap: themeScope == null
                      ? null
                      : () => themeScope.onChanged(
                          isDark ? ThemeMode.light : ThemeMode.dark,
                        ),
                  child: Row(
                    children: [
                      SquircleIcon(
                        isDark
                            ? Icons.dark_mode_outlined
                            : Icons.light_mode_outlined,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isDark
                                  ? 'Mode Gelap (Dark)'
                                  : 'Mode Terang (Light)',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: glass.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              themeScope?.themeMode == ThemeMode.system
                                  ? 'Mengikuti sistem'
                                  : isDark
                                  ? 'Nyaman untuk patroli malam'
                                  : 'Lebih jelas di siang hari',
                              style: TextStyle(
                                fontSize: 11,
                                color: glass.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (themeScope != null)
                        GlassSwitch(
                          value: isDark,
                          onChanged: (_) {
                            themeScope.onChanged(
                              isDark ? ThemeMode.light : ThemeMode.dark,
                            );
                          },
                        ),
                    ],
                  ),
                ),
                if (themeScope != null &&
                    themeScope.themeMode != ThemeMode.system)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => themeScope.onChanged(ThemeMode.system),
                      icon: const Icon(
                        Icons.settings_suggest_outlined,
                        size: 16,
                      ),
                      label: const Text('Ikuti sistem'),
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),
                const Eyebrow('Informasi & Sistem'),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: MenuTile(
                        icon: Icons.storage_outlined,
                        title: 'Mode offline',
                        subtitle: 'Data lokal, sinkron saat online',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MenuTile(
                        icon: Icons.face_retouching_natural,
                        title: 'Verifikasi Wajah',
                        subtitle: 'Catat hasil dan status model',
                        onTap: () => Navigator.of(context).push(
                          SlidePageRoute(
                            builder: (_) => const FaceVerificationScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: MenuTile(
                        icon: Icons.info_outline,
                        title: 'SecPat Mobile',
                        subtitle: 'Versi $appVersion',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MenuTile(
                        icon: Icons.radio,
                        title: 'Kontak Posko',
                        subtitle: 'Saluran darurat pusat komando',
                        onTap: () => EmergencyCallHelper().showAndCall(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                OutlinedButton.icon(
                  onPressed: () =>
                      context.read<AuthBloc>().add(const LogoutRequested()),
                  icon: const Icon(Icons.logout, size: 16),
                  label: const Text('Keluar'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: glass.danger,
                    backgroundColor: glass.dangerBg,
                    side: BorderSide(color: glass.dangerBorder),
                    minimumSize: const Size.fromHeight(44),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _UserHeader extends StatelessWidget {
  final User? user;

  const _UserHeader({this.user});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final glass = GlassColors.of(context);
    return Column(
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: glass.elevated,
            border: Border.all(color: glass.borderStrong),
          ),
          child: Icon(Icons.person, size: 28, color: glass.textPrimary),
        ),
        const SizedBox(height: 10),
        Text(
          user?.name ?? 'Pengguna',
          style: theme.textTheme.titleLarge?.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 2),
        Text(
          user?.username ?? '-',
          style: TextStyle(fontSize: 12, color: glass.textMuted),
        ),
        if (user != null) ...[
          const SizedBox(height: 8),
          AppBadge(
            _roleLabel(user!.role),
            tone: BadgeTone.neutral,
            icon: Icons.badge_outlined,
          ),
        ],
      ],
    );
  }
}

String _roleLabel(String role) => switch (role) {
  'guard' => 'Satpam',
  'supervisor' => 'Supervisor',
  'admin' => 'Admin',
  _ => role,
};
