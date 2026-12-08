import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          children: [
            _UserCard(user: user),
            const SizedBox(height: 24),
            const Divider(),
            const ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('SecPat Mobile'),
              subtitle: Text('Aplikasi patroli keamanan fase 2'),
            ),
            const ListTile(
              leading: Icon(Icons.storage_outlined),
              title: Text('Mode offline'),
              subtitle: Text('Data tersimpan lokal dan disinkronkan saat online'),
            ),
            ListTile(
              leading: const Icon(Icons.face_retouching_natural),
              title: const Text('Verifikasi Wajah'),
              subtitle: const Text('Catat hasil pemeriksaan dan status model'),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const FaceVerificationScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () {
                context.read<AuthBloc>().add(const LogoutRequested());
              },
              icon: const Icon(Icons.logout),
              label: const Text('Keluar'),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _UserCard extends StatelessWidget {
  final User? user;

  const _UserCard({this.user});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        const CircleAvatar(
          radius: 36,
          child: Icon(Icons.person, size: 40),
        ),
        const SizedBox(height: 12),
        Text(
          user?.name ?? 'Pengguna',
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 4),
        Text(
          user?.username ?? '-',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (user != null) ...[
          const SizedBox(height: 4),
          Chip(label: Text(user!.role)),
        ],
      ],
    );
  }
}
