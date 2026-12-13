import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:secpat_mobile/features/sync/presentation/bloc/sync_bloc.dart';

class SyncStatusAction extends StatelessWidget {
  const SyncStatusAction({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SyncBloc, SyncState>(
      builder: (context, state) {
        final status = state.status;
        final pending = state.pendingCount;
        final message = state.message;

        // Show nothing if idle and no pending
        if (status == SyncStatus.idle && pending == 0) {
          return const SizedBox.shrink();
        }

        // A push backlog must stay visible even when the last pull failed or
        // succeeded: never hide it behind another status.
        if (pending > 0 &&
            status != SyncStatus.inProgress &&
            status != SyncStatus.needsReview) {
          final pullNote =
              state.pullFailed && state.pullError != null
                  ? ' · ${state.pullError}'
                  : '';
          return IconButton(
            icon: const Icon(Icons.cloud_upload, color: Colors.grey),
            tooltip: '$pending event menunggu terkirim$pullNote',
            onPressed: null,
          );
        }

        IconData icon;
        Color color;
        String tooltip;

        switch (status) {
          case SyncStatus.inProgress:
            icon = Icons.sync;
            color = Colors.blue;
            tooltip = 'Sinkronisasi berjalan...';
            break;
          case SyncStatus.success:
            icon = Icons.cloud_done;
            color = Colors.green;
            tooltip = 'Sinkronisasi selesai';
            break;
          case SyncStatus.error:
            icon = Icons.cloud_off;
            color = Colors.orange;
            tooltip = message ?? 'Sinkronisasi gagal';
            break;
          case SyncStatus.needsReview:
            icon = Icons.warning_amber_rounded;
            color = Colors.red;
            tooltip = message ?? 'Ada event yang ditolak';
            break;
          case SyncStatus.offline:
            icon = Icons.cloud_off;
            color = Colors.grey;
            tooltip = 'Offline';
            break;
          default:
            if (pending > 0) {
              icon = Icons.cloud_upload;
              color = Colors.grey;
              tooltip = '$pending event menunggu terkirim';
            } else {
              return const SizedBox.shrink();
            }
        }

        return IconButton(
          icon: status == SyncStatus.inProgress
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(icon, color: color),
          tooltip: tooltip,
          onPressed:
              status == SyncStatus.error || status == SyncStatus.needsReview
                  ? () {
                      context.read<SyncBloc>().add(const SyncRequested(force: true));
                    }
                  : null,
        );
      },
    );
  }
}
