import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/core/widgets/glass_card.dart';
import 'package:secpat_mobile/core/widgets/page_header.dart';
import 'package:secpat_mobile/features/incident/presentation/widgets/priority_chip.dart';

import '../bloc/incident_bloc.dart';
import '../../domain/entities/incident.dart';
import '../../domain/repositories/incident_repository.dart';
import '../../domain/usecases/get_incident_priorities_usecase.dart';
import '../widgets/incident_detail_error.dart';
import '../widgets/incident_detail_sheet.dart';
import '../../../../core/emergency/sos_action.dart';

class UrgentInboxScreen extends StatefulWidget {
  const UrgentInboxScreen({super.key});

  @override
  State<UrgentInboxScreen> createState() => _UrgentInboxScreenState();
}

class _UrgentInboxScreenState extends State<UrgentInboxScreen> {
  Map<String, IncidentPriority> _priorityMap = {};

  @override
  void initState() {
    super.initState();
    _loadPriorities();
    context.read<IncidentBloc>().add(const LoadUrgentIncidents());
  }

  Future<void> _loadPriorities() async {
    try {
      final getPrioritiesUseCase = GetIncidentPrioritiesUseCase(
        context.read<IncidentRepository>(),
      );
      final priorities = await getPrioritiesUseCase();
      if (!mounted) return;
      setState(() {
        _priorityMap = {
          for (final priority in priorities) priority.id: priority,
        };
      });
    } catch (_) {
      // Priorities belum tersedia lokal; badge fallback tetap "URGENT".
    }
  }

  Future<void> _onRefresh() async {
    context.read<IncidentBloc>().add(const RefreshUrgentIncidents());
  }

  Future<void> _openDetail(Incident incident) async {
    final repository = context.read<IncidentRepository>();
    final bloc = context.read<IncidentBloc>();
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
          onAcknowledge: () {
            bloc.add(AcknowledgeIncident(incident.id));
            Navigator.of(sheetContext).maybePop();
          },
        ),
      );
    } catch (_) {
      if (!mounted) return;
      showIncidentDetailError(context, onRetry: () => _openDetail(incident));
    }
  }

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    return Scaffold(
      backgroundColor: glass.canvas,
      body: SafeArea(
        child: Column(
          children: [
            PageHeader(
              title: 'Inbox Insiden Urgent',
              subtitle: 'Peringatan prioritas tinggi',
              actions: [
                OutlinedButton.icon(
                  onPressed: () => showSosAction(context),
                  icon: const Icon(Icons.phone_in_talk, size: 16),
                  label: const Text('SOS'),
                ),
              ],
            ),
            Expanded(
              child: BlocBuilder<IncidentBloc, IncidentState>(
                builder: (context, state) {
                  final incidents = state.urgentIncidents;

                  if (state.status == IncidentStatus.loading &&
                      incidents.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (incidents.isEmpty) {
                    return RefreshIndicator(
                      onRefresh: _onRefresh,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        children: [
                          const SizedBox(height: 80),
                          GlassCard(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.inbox_outlined,
                                  size: 48,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'Tidak ada insiden urgent',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  state.errorMessage ?? 'Insiden urgent akan muncul otomatis di sini.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: _onRefresh,
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: incidents.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final incident = incidents[index];
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                          child: GlassCard(
                            padding: EdgeInsets.zero,
                            child: _IncidentListTile(
                              incident: incident,
                              priority: _priorityMap[incident.priorityId ?? ''],
                              onOpenDetail: () => _openDetail(incident),
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IncidentListTile extends StatelessWidget {
  final Incident incident;
  final IncidentPriority? priority;
  final VoidCallback onOpenDetail;

  const _IncidentListTile({
    required this.incident,
    required this.priority,
    required this.onOpenDetail,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rawColor = priority?.color;

    return InkWell(
      onTap: onOpenDetail,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    incident.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                PriorityChip(
                  label: priority?.name ?? 'URGENT',
                  colorHex: rawColor,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(incident.description),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.schedule, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  _formatTime(
                    incident.receivedAtServer ??
                        incident.reportedAtDevice ??
                        DateTime.now(),
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
                const Spacer(),
                Icon(Icons.chevron_right, size: 18, color: Colors.grey[600]),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime.toLocal());

    if (difference.inMinutes < 1) {
      return 'Baru saja';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} mnt lalu';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} jam lalu';
    } else {
      return DateFormat('dd/MM/yyyy HH:mm').format(dateTime.toLocal());
    }
  }
}
