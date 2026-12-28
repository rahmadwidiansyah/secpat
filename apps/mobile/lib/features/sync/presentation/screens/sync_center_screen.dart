import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/database/app_database.dart' hide SyncState;
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/page_header.dart';
import '../bloc/sync_bloc.dart';

class SyncCenterScreen extends StatefulWidget {
  const SyncCenterScreen({super.key, this.loadRejected, this.loadArchived});

  final Future<List<OutboxData>> Function()? loadRejected;
  final Future<List<OutboxData>> Function()? loadArchived;

  @override
  State<SyncCenterScreen> createState() => _SyncCenterScreenState();
}

class _SyncCenterScreenState extends State<SyncCenterScreen> {
  List<OutboxData> _items = const [];
  List<OutboxData> _archived = const [];
  bool _loading = true;
  String? _error;
  DateTime? _lastUpdated;
  bool _wasSyncing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final database = widget.loadRejected == null
          ? context.read<AppDatabase>()
          : null;
      final items =
          await (widget.loadRejected ??
              () => database!.outboxDao.getRejectedOutbox())();
      final archived =
          await (widget.loadArchived ??
              (widget.loadRejected != null
                  ? () async => <OutboxData>[]
                  : () => database!.outboxDao.getArchivedOutbox()))();
      if (!mounted) return;
      setState(() {
        _items = items;
        _archived = archived;
        _lastUpdated = DateTime.now();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memperbarui daftar. Data terakhir tetap ditampilkan.';
        _loading = false;
      });
    }
  }

  Future<void> _archive(OutboxData item) async {
    final controller = TextEditingController(text: 'Bukti sudah ditinjau');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Arsipkan bukti?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Item tidak dikirim ke server dan tetap tersimpan di perangkat. '
              'File media tidak dihapus.',
            ),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              decoration: const InputDecoration(labelText: 'Alasan arsip'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Arsipkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context.read<AppDatabase>().outboxDao.archiveOutbox(
      item.id,
      controller.text.trim().isEmpty ? 'Tanpa alasan' : controller.text.trim(),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);

    return Scaffold(
      backgroundColor: glass.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: BlocConsumer<SyncBloc, SyncState>(
            listener: (context, state) {
              final syncing = state.status == SyncStatus.inProgress;
              if (_wasSyncing && !syncing) _load();
              _wasSyncing = syncing;
            },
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
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _Chip(
                              key: const ValueKey('sync-connection-chip'),
                              label: state.connectionLabel,
                              color: glass.accentText,
                            ),
                            _Chip(
                              key: const ValueKey('sync-data-chip'),
                              label: state.dataLabel,
                              color: glass.warning,
                            ),
                            _Chip(
                              key: const ValueKey('sync-pending-chip'),
                              label: '${state.pendingCount} data menunggu',
                              color: glass.textSecondary,
                            ),
                          ],
                        ),
                        if (state.rejectedCount > 0) ...[
                          const SizedBox(height: 6),
                          _Chip(
                            label: '${state.rejectedCount} perlu tindak lanjut',
                            color: glass.danger,
                          ),
                        ],
                        if (state.message != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            state.message!,
                            style: TextStyle(
                              color: glass.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            FilledButton.icon(
                              onPressed: () => context.read<SyncBloc>().add(
                                const SyncRequested(force: true),
                              ),
                              icon: const Icon(Icons.sync, size: 16),
                              label: const Text('Sinkron sekarang'),
                            ),
                            OutlinedButton.icon(
                              onPressed: _loading ? null : _load,
                              icon: const Icon(Icons.refresh, size: 16),
                              label: const Text('Muat ulang'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Item perlu tindak lanjut',
                          style: TextStyle(
                            color: glass.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (_lastUpdated != null)
                        Text(
                          'Diperbarui ${_lastUpdated!.toLocal().toString().substring(11, 19)}',
                          style: TextStyle(
                            color: glass.textMuted,
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                  if (_loading) ...[
                    const SizedBox(height: 6),
                    const LinearProgressIndicator(minHeight: 2),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _error!,
                      style: TextStyle(color: glass.danger, fontSize: 12),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Expanded(
                    child: ListView(
                      children: [
                        if (_items.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 32),
                            child: Center(
                              child: Text(
                                'Belum ada item perlu tindak lanjut',
                                style: TextStyle(color: glass.textMuted),
                              ),
                            ),
                          )
                        else
                          for (final item in _items) ...[
                            GlassCard(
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
                                    style: TextStyle(
                                      color: glass.textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      onPressed: () => _archive(item),
                                      child: const Text('Arsipkan bukti'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                        if (_archived.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Arsip bukti',
                            style: TextStyle(
                              color: glass.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          for (final item in _archived) ...[
                            GlassCard(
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
                                    'Diarsipkan · ${item.archiveReason ?? 'Tanpa alasan'}',
                                    style: TextStyle(
                                      color: glass.textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Hapus permanen menunggu kebijakan retensi.',
                                    style: TextStyle(
                                      color: glass.textMuted,
                                      fontSize: 10.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                        ],
                      ],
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
  const _Chip({super.key, required this.label, required this.color});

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
      alignment: Alignment.center,
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(color: color, fontSize: 11),
      ),
    );
  }
}
