import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../sync/presentation/bloc/sync_bloc.dart';
import '../../../../core/theme/app_theme.dart';

class GlassTopBar extends StatelessWidget {
  const GlassTopBar({super.key});

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);

    return SafeArea(
      bottom: false,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              color: glass.nav,
              border: Border(bottom: BorderSide(color: glass.border)),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: glass.input,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: glass.border),
                  ),
                  child: Icon(Icons.shield_outlined,
                      size: 20, color: glass.textPrimary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TVRI Security',
                        style: TextStyle(
                          color: glass.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                        ),
                      ),
                      Text(
                        'Security Patrol',
                        style: TextStyle(
                          color: glass.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const SyncPill(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SyncPill extends StatelessWidget {
  const SyncPill({super.key});

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    return BlocBuilder<SyncBloc, SyncState>(
      builder: (context, state) {
        final status = state.status;
        final pending = state.pendingCount;

        final (label, icon, color, background, border) = switch (status) {
          SyncStatus.inProgress => (
              'Menyinkronkan',
              Icons.sync,
              glass.textSecondary,
              glass.input,
              glass.border,
            ),
          SyncStatus.success => (
              'Tersinkron',
              Icons.cloud_done,
              glass.success,
              glass.successBg,
              glass.successBorder,
            ),
          SyncStatus.error => (
              'Sync tertunda',
              Icons.cloud_off,
              glass.warning,
              glass.warningBg,
              glass.warningBorder,
            ),
          SyncStatus.needsReview => (
              'Perlu ditinjau',
              Icons.warning_amber_rounded,
              glass.danger,
              glass.dangerBg,
              glass.dangerBorder,
            ),
          SyncStatus.offline => (
              'Offline',
              Icons.cloud_off,
              glass.textMuted,
              glass.input,
              glass.border,
            ),
          _ => pending > 0
              ? (
                  '$pending menunggu',
                  Icons.cloud_queue,
                  glass.warning,
                  glass.warningBg,
                  glass.warningBorder,
                )
              : (
                  'Tersinkron',
                  Icons.cloud_done,
                  glass.success,
                  glass.successBg,
                  glass.successBorder,
                ),
        };

        final needsRetry = status == SyncStatus.error ||
            status == SyncStatus.needsReview ||
            status == SyncStatus.offline ||
            pending > 0;

        return Semantics(
          button: needsRetry,
          label: 'Status sinkronisasi: $label',
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: needsRetry
                ? () => context
                    .read<SyncBloc>()
                    .add(const SyncRequested(force: true))
                : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (status == SyncStatus.inProgress)
                    SizedBox(
                      width: 13,
                      height: 13,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: color,
                      ),
                    )
                  else
                    Icon(icon, size: 12, color: color),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
