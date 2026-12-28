import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/emergency/sos_action.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/page_header.dart';
import '../../domain/entities/incident.dart';
import '../../domain/incident_status.dart';
import '../../domain/repositories/incident_repository.dart';
import '../bloc/incident_bloc.dart' hide IncidentStatus;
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

/// Unified incident page: all reports, urgent inbox, and SOS in one place.
/// Remote loads fall back to the local cache and say so.
class IncidentFeedScreen extends StatefulWidget {
  const IncidentFeedScreen({
    super.key,
    this.initialFilter = IncidentFilter.all,
    this.loadIncidents,
    this.loadCachedIncidents,
    this.loadUrgentPriorityIds,
    this.urgentPriorityIds = const {},
  });

  final IncidentFilter initialFilter;
  final Future<List<Incident>> Function()? loadIncidents;
  final Future<List<Incident>> Function()? loadCachedIncidents;
  final Future<Set<String>> Function()? loadUrgentPriorityIds;
  final Set<String> urgentPriorityIds;

  @override
  State<IncidentFeedScreen> createState() => _IncidentFeedScreenState();
}

class _IncidentFeedScreenState extends State<IncidentFeedScreen> {
  late IncidentFilter _filter;
  List<Incident>? _items;
  bool _fromCache = false;
  bool _loading = true;
  Set<String> _urgentPriorityIds = const {};
  bool _contextLoaded = false;
  IncidentBloc? _bloc;
  StreamSubscription<IncidentState>? _blocSub;
  List<Incident> _urgentFromBloc = const [];

  @override
  void initState() {
    super.initState();
    _filter = widget.initialFilter;
    _urgentPriorityIds = {...widget.urgentPriorityIds};
    unawaited(_load());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_contextLoaded) return;
    _contextLoaded = true;

    final bloc = _maybeIncidentBloc();
    if (bloc != null) {
      _bloc = bloc;
      try {
        _urgentFromBloc = bloc.state.urgentIncidents;
      } catch (_) {
        _urgentFromBloc = const [];
      }
      _blocSub = bloc.stream.listen((state) {
        if (!mounted) return;
        setState(() => _urgentFromBloc = state.urgentIncidents);
      });
      bloc.add(const LoadUrgentIncidents());
    }
    unawaited(_loadUrgentPriorityIds());
  }

  @override
  void dispose() {
    _blocSub?.cancel();
    super.dispose();
  }

  IncidentBloc? _maybeIncidentBloc() {
    try {
      return context.read<IncidentBloc>();
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadUrgentPriorityIds() async {
    try {
      final Set<String> ids;
      if (widget.loadUrgentPriorityIds != null) {
        ids = await widget.loadUrgentPriorityIds!();
      } else {
        final priorities = await context
            .read<IncidentRepository>()
            .getPriorities();
        ids = priorities
            .where((priority) => priority.code == 'urgent')
            .map((priority) => priority.id)
            .toSet();
      }
      if (!mounted) return;
      setState(() {
        _urgentPriorityIds = {..._urgentPriorityIds, ...ids};
      });
    } catch (_) {
      // Prioritas belum tersedia lokal; id dari inbox darurat tetap dipakai.
    }
  }

  Set<String> get _effectiveUrgentIds => {
    ..._urgentPriorityIds,
    for (final incident in _urgentFromBloc)
      if (incident.priorityId != null) incident.priorityId!,
  };

  List<Incident> get _mergedItems {
    final byId = <String, Incident>{};
    for (final incident in _items ?? const <Incident>[]) {
      byId[incident.id] = incident;
    }
    for (final incident in _urgentFromBloc) {
      byId[incident.id] = incident;
    }
    return byId.values.toList(growable: false);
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
      List<Incident> cached;
      if (widget.loadCachedIncidents != null) {
        try {
          cached = await widget.loadCachedIncidents!();
        } catch (_) {
          cached = const <Incident>[];
        }
      } else {
        try {
          cached = await context
              .read<IncidentRepository>()
              .getIncidentHistory();
        } catch (_) {
          cached = const <Incident>[];
        }
      }
      if (!mounted) return;
      setState(() {
        _items = cached;
        _fromCache = true;
        _loading = false;
      });
    }
  }

  Future<void> _refresh() async {
    _bloc?.add(const RefreshUrgentIncidents());
    await Future.wait([_load(), _loadUrgentPriorityIds()]);
  }

  String _emptyLabel(IncidentFilter filter) => switch (filter) {
    IncidentFilter.all => 'Belum ada laporan insiden.',
    IncidentFilter.urgent => 'Tidak ada laporan darurat.',
    IncidentFilter.inProgress => 'Tidak ada laporan yang sedang diproses.',
    IncidentFilter.resolved => 'Belum ada laporan yang selesai.',
  };

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final urgentIds = _effectiveUrgentIds;
    final filtered = applyIncidentFilter(
      _mergedItems,
      _filter,
      urgentPriorityIds: urgentIds,
    );

    return Scaffold(
      backgroundColor: glass.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(
              title: 'Semua Laporan Insiden',
              subtitle: 'Laporan insiden & darurat yang dapat Anda lihat',
              actions: [
                OutlinedButton.icon(
                  onPressed: () => showSosAction(context),
                  icon: const Icon(Icons.phone_in_talk, size: 16),
                  label: const Text('SOS'),
                ),
              ],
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
                  : RefreshIndicator(
                      onRefresh: _refresh,
                      child: filtered.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(24),
                              children: [
                                const SizedBox(height: 120),
                                Center(
                                  child: Text(
                                    _emptyLabel(_filter),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: glass.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, index) => _IncidentCard(
                                incident: filtered[index],
                                isUrgent: urgentIds.contains(
                                  filtered[index].priorityId,
                                ),
                                onTap: () => _openDetail(filtered[index]),
                              ),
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
          onAcknowledge: () =>
              unawaited(_acknowledgeIncident(incident.id, sheetContext)),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      showIncidentDetailError(context, onRetry: () => _openDetail(incident));
    }
  }

  Future<void> _acknowledgeIncident(
    String incidentId,
    BuildContext sheetContext,
  ) async {
    final bloc = _bloc;
    if (bloc != null) {
      bloc.add(AcknowledgeIncident(incidentId));
    } else {
      await context.read<IncidentRepository>().acknowledgeIncident(incidentId);
    }
    if (sheetContext.mounted) Navigator.of(sheetContext).maybePop();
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
