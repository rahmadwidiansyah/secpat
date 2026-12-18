import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/database/app_database.dart' hide SyncState;
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/page_header.dart';
import '../bloc/sync_bloc.dart';

class SyncCenterScreen extends StatefulWidget {
  const SyncCenterScreen({super.key, this.loadRejected});

  final Future<List<OutboxData>> Function()? loadRejected;

  @override
  State<SyncCenterScreen> createState() => _SyncCenterScreenState();
}

class _SyncCenterScreenState extends State<SyncCenterScreen> {
  late Future<List<OutboxData>> _rejected;

  @override
  void initState() {
    super.initState();
    _rejected = (widget.loadRejected ??
        () => context.read<AppDatabase>().outboxDao.getRejectedOutbox())();
  }

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);

    return Scaffold(
      backgroundColor: glass.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: BlocBuilder<SyncBloc, SyncState>(
            builder: (context, state) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const PageHeader(
                    title: 'Status Sinkronisasi',
                    subtitle: 'Koneksi dan data ditampilkan terpisah',
                  ),
                  const SizedBox(height: 12),
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _Chip(label: state.connectionLabel, color: glass.accentText),
                            _Chip(label: state.dataLabel, color: glass.warning),
                            _Chip(
                              label: '${state.pendingCount} data menunggu',
                              color: glass.textSecondary,
                            ),
                          ],
                        ),
                        if (state.message != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            state.message!,
                            style: TextStyle(color: glass.textSecondary, fontSize: 12),
                          ),
                        ],
                        const SizedBox(height: 10),
                        FilledButton.icon(
                          onPressed: () => context.read<SyncBloc>().add(
                                const SyncRequested(force: true),
                              ),
                          icon: const Icon(Icons.sync, size: 16),
                          label: const Text('Sinkron sekarang'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Item perlu tindak lanjut',
                    style: TextStyle(
                      color: glass.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: FutureBuilder<List<OutboxData>>(
                      future: _rejected,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        final items = snapshot.data ?? const <OutboxData>[];
                        if (items.isEmpty) {
                          return Center(
                            child: Text(
                              'Belum ada item perlu tindak lanjut',
                              style: TextStyle(color: glass.textMuted),
                            ),
                          );
                        }
                        return ListView.separated(
                          itemCount: items.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final item = items[index];
                            return GlassCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.eventType,
                                    style: TextStyle(
                                      color: glass.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Percobaan ${item.attempts} · ${item.lastError ?? 'Alasan belum tersedia'}',
                                    style: TextStyle(color: glass.textSecondary, fontSize: 11.5),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 11)),
    );
  }
}
