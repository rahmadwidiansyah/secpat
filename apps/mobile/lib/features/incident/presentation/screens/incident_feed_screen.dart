import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/page_header.dart';
import '../../domain/entities/incident.dart';
import '../../domain/incident_status.dart';
import '../../domain/repositories/incident_repository.dart';
import '../widgets/incident_detail_sheet.dart';
import '../widgets/incident_detail_error.dart';
import '../widgets/incident_status_pill.dart';

enum IncidentFilter { all, urgent, inProgress, resolved }

/// Pure filter used by the feed and by tests. Urgency is decided by the
/// caller's priority-id set because [Incident] only carries `priorityId`.
List<Incident> applyIncidentFilter(
  List<Incident> items,
  IncidentFilter filter, {
  Set<String> urgentPriorityIds = const {},
}) {
  switch (filter) {
    case IncidentFilter.all:
      return items;
    case IncidentFilter.urgent:
      return items
          .where((i) => urgentPriorityIds.contains(i.priorityId))
          .toList(growable: false);
    case IncidentFilter.inProgress:
      return items
          .where((i) {
            final status = IncidentStatus.fromWire(i.status);
            return status == IncidentStatus.inProgress ||
                status == IncidentStatus.verified;
          })
          .toList(growable: false);
    case IncidentFilter.resolved:
      return items
          .where((i) {
            final status = IncidentStatus.fromWire(i.status);
            return status == IncidentStatus.resolved ||
                status == IncidentStatus.closed;
          })
          .toList(growable: false);
  }
}

/// All incident reports with filter pills. When the remote load fails it shows
/// whatever the local cache returns and says so.
class IncidentFeedScreen extends StatefulWidget {
  const IncidentFeedScreen({
    super.key,
    this.loadIncidents,
    this.loadCachedIncidents,
    this.urgentPriorityIds = const {},
  });

  final Future<List<Incident>> Function()? loadIncidents;
  final Future<List<Incident>> Function()? loadCachedIncidents;
  final Set<String> urgentPriorityIds;

  @override
  State<IncidentFeedScreen> createState() => _IncidentFeedScreenState();
}

class _IncidentFeedScreenState extends State<IncidentFeedScreen> {
  IncidentFilter _filter = IncidentFilter.all;
  List<Incident>? _items;
  bool _fromCache = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final loader =
          widget.loadIncidents ??
          () => context.read<IncidentRepository>().getIncidentHistory();
      final items = await loader();
      if (!mounted) return;
      setState(() {
        _items = items;
        _fromCache = false;
        _loading = false;
      });
    } catch (_) {
      final cached = widget.loadCachedIncidents == null
          ? const <Incident>[]
          : await widget.loadCachedIncidents!();
      if (!mounted) return;
      setState(() {
        _items = cached;
        _fromCache = true;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final filtered = applyIncidentFilter(
      _items ?? const [],
      _filter,
      urgentPriorityIds: widget.urgentPriorityIds,
    );

    return Scaffold(
      backgroundColor: glass.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PageHeader(
              title: 'Semua Laporan Insiden',
              subtitle: 'Laporan insiden yang dapat Anda lihat',
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  for (final filter in IncidentFilter.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(_filterLabel(filter)),
                        selected: _filter == filter,
                        onSelected: (_) => setState(() => _filter = filter),
                      ),
                    ),
                ],
              ),
            ),
            if (_filter == IncidentFilter.inProgress)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                child: Text(
                  'Diproses berarti sudah diverifikasi atau sedang ditindaklanjuti.',
                  style: TextStyle(color: glass.textMuted, fontSize: 11),
                ),
              ),
            if (_fromCache)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(
                  children: [
                    Icon(
                      Icons.cloud_off_outlined,
                      size: 14,
                      color: glass.warning,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Data tersimpan di perangkat · dapat belum terbaru',
                      style: TextStyle(color: glass.textMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: _loading
                  ? Center(
                      child: Text(
                        'Memuat laporan…',
                        style: TextStyle(color: glass.textMuted),
                      ),
                    )
                  : filtered.isEmpty
                  ? Center(
                      child: Text(
                        'Belum ada laporan insiden.',
                        style: TextStyle(color: glass.textMuted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) => _IncidentCard(
                        incident: filtered[index],
                        isUrgent: widget.urgentPriorityIds.contains(
                          filtered[index].priorityId,
                        ),
                        onTap: () => _openDetail(filtered[index]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openDetail(Incident incident) async {
    final repository = context.read<IncidentRepository>();
    try {
      final detail = await repository.getIncidentDetail(incident.id);
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: GlassColors.of(context).sheet,
        builder: (sheetContext) => IncidentDetailSheet(
          detail: detail,
          onClose: () => Navigator.of(sheetContext).maybePop(),
          onAcknowledge: () async {
            await repository.acknowledgeIncident(incident.id);
            if (!mounted) return;
            Navigator.of(sheetContext).maybePop();
          },
        ),
      );
    } catch (_) {
      if (!mounted) return;
      showIncidentDetailError(context, onRetry: () => _openDetail(incident));
    }
  }

  String _filterLabel(IncidentFilter filter) => switch (filter) {
    IncidentFilter.all => 'Semua',
    IncidentFilter.urgent => 'Darurat',
    IncidentFilter.inProgress => 'Diproses',
    IncidentFilter.resolved => 'Selesai',
  };
}

class _IncidentCard extends StatelessWidget {
  const _IncidentCard({
    required this.incident,
    required this.isUrgent,
    required this.onTap,
  });

  final Incident incident;
  final bool isUrgent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);

    return GlassCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  incident.reportNumber ?? incident.id,
                  style: TextStyle(
                    color: glass.textMuted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IncidentStatusPill(status: incident.status, urgent: isUrgent),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            incident.title,
            style: TextStyle(
              color: glass.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            [
              if (incident.checkpointId != null) incident.checkpointId!,
              'Pelapor ${_reporterLabel(incident)}',
              _relative(incident.receivedAtServer ?? incident.reportedAtDevice),
            ].join(' · '),
            style: TextStyle(color: glass.textMuted, fontSize: 10.5),
          ),
          if (incident.recipientsTotal > 0) ...[
            const SizedBox(height: 4),
            Text(
              'Konfirmasi ${incident.recipientsAcknowledged}/${incident.recipientsTotal} penerima',
              style: TextStyle(color: glass.textSecondary, fontSize: 10.5),
            ),
          ],
        ],
      ),
    );
  }

  String _reporterLabel(Incident incident) {
    final name = incident.reporterName?.trim();
    if (name != null && name.isNotEmpty) return name;
    final id = incident.reporterUserId.trim();
    if (id.isEmpty) return '-';
    final uuidLike = RegExp(r'^[0-9a-fA-F-]{20,}$').hasMatch(id);
    return uuidLike ? 'tidak diketahui' : id;
  }

  String _relative(DateTime? at) {
    if (at == null) return 'Waktu tidak tercatat';
    final diff = DateTime.now().difference(at.toLocal());
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    return '${diff.inDays} hari lalu';
  }
}
