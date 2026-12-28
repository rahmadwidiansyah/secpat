import 'package:secpat_mobile/core/navigation/slide_page_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/core/theme/app_tokens.dart';
import 'package:secpat_mobile/core/theme/theme_mode_scope.dart';
import 'package:secpat_mobile/core/utils/role_label.dart';
import 'package:secpat_mobile/core/widgets/glass_card.dart';
import 'package:secpat_mobile/core/widgets/primitives.dart';
import 'package:secpat_mobile/features/auth/domain/entities/user.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:secpat_mobile/features/face_verification/presentation/screens/face_verification_screen.dart';
import 'package:secpat_mobile/features/shell/presentation/widgets/profile_avatar.dart';
import 'package:secpat_mobile/core/emergency/sos_action.dart';
import 'package:secpat_mobile/features/update/data/update_service.dart';
import 'package:secpat_mobile/features/update/domain/update_check_result.dart';
import 'package:secpat_mobile/features/update/presentation/update_dialog.dart';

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
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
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
                                        ? 'Mengikuti sistem · ${isDark ? 'gelap' : 'terang'}'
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
                              title: 'TVRI Security',
                              subtitle: 'Versi $appVersion',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: MenuTile(
                              icon: Icons.radio,
                              title: 'Kontak Posko',
                              subtitle: 'Saluran darurat pusat komando',
                              onTap: () => showSosAction(context),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const _UpdateMenuTile(),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: OutlinedButton.icon(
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
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _UpdateMenuTile extends StatefulWidget {
  const _UpdateMenuTile();

  @override
  State<_UpdateMenuTile> createState() => _UpdateMenuTileState();
}

class _UpdateMenuTileState extends State<_UpdateMenuTile> {
  UpdateGateway? _gateway;
  String? _versionName;
  bool _checking = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final gateway = _maybeGateway(context);
    if (!identical(gateway, _gateway)) {
      _gateway = gateway;
      if (gateway != null) {
        _loadVersion(gateway);
      }
    }
  }

  UpdateGateway? _maybeGateway(BuildContext context) {
    try {
      return context.read<UpdateGateway>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _loadVersion(UpdateGateway gateway) async {
    try {
      final version = await gateway.currentVersion();
      if (!mounted || !identical(gateway, _gateway)) return;
      setState(() => _versionName = version.versionName);
    } catch (_) {
      // Versi runtime tidak tersedia (mis. test): tetap tampilkan versi build.
    }
  }

  Future<void> _checkForUpdate() async {
    final gateway = _gateway;
    if (gateway == null || _checking) return;
    setState(() => _checking = true);
    try {
      final version = await gateway.currentVersion();
      if (!mounted) return;
      setState(() => _versionName = version.versionName);
      final result = await gateway.checkForUpdate(
        currentVersionCode: version.versionCode,
        force: true,
      );
      if (!mounted) return;
      if (result is UpdateAvailable) {
        await showUpdateAvailableDialog(
          context: context,
          gateway: gateway,
          info: result.info,
          currentVersionCode: version.versionCode,
        );
      } else if (result is UpToDate) {
        _showMessage(
          result.latest == null
              ? 'Belum ada rilis pembaruan.'
              : 'Aplikasi sudah versi terbaru (${version.versionName}).',
        );
      } else if (result is UpdateCheckFailed) {
        _showMessage(result.message);
      }
    } catch (_) {
      if (mounted) _showMessage('Gagal memeriksa pembaruan.');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));
  }

  String _subtitle() {
    final version = _versionName ?? appVersion;
    if (_checking) return 'Memeriksa pembaruan...';
    if (_gateway == null) return 'Versi $version';
    return 'Versi $version • ketuk untuk memeriksa';
  }

  @override
  Widget build(BuildContext context) {
    final gateway = _gateway;
    return MenuTile(
      icon: _checking ? Icons.hourglass_top_outlined : Icons.system_update_alt,
      title: 'Cek Pembaruan',
      subtitle: _subtitle(),
      onTap: gateway == null || _checking ? null : _checkForUpdate,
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
        ProfileAvatar(userId: user?.id, name: user?.name),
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
            accountRoleLabel(user!.role),
            tone: BadgeTone.neutral,
            icon: Icons.badge_outlined,
          ),
        ],
      ],
    );
  }
}
