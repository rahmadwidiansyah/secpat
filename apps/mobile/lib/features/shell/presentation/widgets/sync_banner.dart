import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../sync/presentation/bloc/sync_bloc.dart';

/// Persistent, human-readable sync status. The app-bar icon alone hides the
/// reason a guard's data has not reached the server.
class SyncBanner extends StatelessWidget {
  const SyncBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SyncBloc, SyncState>(
      builder: (context, state) {
        final status = state.status;
        final pending = state.pendingCount;
        final pullFailed = state.pullFailed;
        final hasError =
            status == SyncStatus.error || status == SyncStatus.needsReview;
        final needsAttention =
            hasError || pullFailed || status == SyncStatus.offline;

        if (!needsAttention && pending == 0) {
          return const SizedBox.shrink();
        }

        final glass = GlassColors.of(context);
        final foreground = hasError ? glass.danger : glass.warning;
        final background = hasError ? glass.dangerBg : glass.warningBg;

        final title = pending > 0
            ? '$pending data belum terkirim'
            : pullFailed
            ? 'Data server tertunda'
            : status == SyncStatus.offline
            ? 'Anda sedang offline'
            : 'Sinkronisasi tertunda';
        final subtitle = pullFailed
            ? 'Pembaruan server tertunda: ${state.pullError ?? 'akan dicoba lagi otomatis'}'
            : pending > 0
            ? (hasError && state.message != null
                ? state.message!
                : 'Tersimpan di perangkat dan dikirim otomatis saat online.')
            : state.message ??
                (status == SyncStatus.offline
                    ? 'Data tetap tersimpan di perangkat dan dikirim saat online.'
                    : 'Akan dicoba lagi otomatis. Anda juga bisa mencoba sekarang.');

        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: foreground.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(
                    hasError ? Icons.cloud_off : Icons.cloud_queue,
                    color: foreground,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: glass.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${state.connectionLabel} · ${state.dataLabel}',
                          style: TextStyle(
                            color: glass.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: glass.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (state.status != SyncStatus.inProgress &&
                      (needsAttention || pending > 0))
                    TextButton(
                      onPressed: () => context.read<SyncBloc>().add(
                        const SyncRequested(force: true),
                      ),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      child: Text(
                        hasError ? 'Coba lagi' : 'Sinkron',
                        style: TextStyle(color: foreground),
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
