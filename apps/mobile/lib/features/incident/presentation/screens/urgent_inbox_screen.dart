import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import 'package:secpat_mobile/core/emergency/emergency_call_helper.dart';

import '../bloc/incident_bloc.dart';
import '../../domain/entities/incident.dart';
import '../../domain/repositories/incident_repository.dart';
import '../../domain/usecases/get_incident_priorities_usecase.dart';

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
      final getPrioritiesUseCase =
          GetIncidentPrioritiesUseCase(context.read<IncidentRepository>());
      final priorities = await getPrioritiesUseCase();
      if (!mounted) return;
      setState(() {
        _priorityMap = {for (final priority in priorities) priority.id: priority};
      });
    } catch (_) {
      // Priorities belum tersedia lokal; badge fallback tetap "URGENT".
    }
  }

  Future<void> _onRefresh() async {
    context.read<IncidentBloc>().add(const RefreshUrgentIncidents());
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _EmergencyHeader(
          onEmergency: () => EmergencyCallHelper().showAndCall(context),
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
                    children: [
                      const SizedBox(height: 120),
                      Center(
                        child: Column(
                          children: [
                            const Icon(
                              Icons.inbox_outlined,
                              size: 64,
                              color: Colors.grey,
                            ),
                            const SizedBox(height: 16),
                            const Text('Tidak ada insiden urgent'),
                            const SizedBox(height: 8),
                            Text(
                              state.errorMessage ??
                                  'Insiden urgent akan muncul di sini',
                              style: const TextStyle(color: Colors.grey),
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
                    return _IncidentListTile(
                      incident: incident,
                      priority: _priorityMap[incident.priorityId ?? ''],
                      onAcknowledge: () {
                        context
                            .read<IncidentBloc>()
                            .add(AcknowledgeIncident(incident.id));
                      },
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _EmergencyHeader extends StatelessWidget {
  final VoidCallback onEmergency;

  const _EmergencyHeader({required this.onEmergency});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Inbox Insiden Urgent',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          FilledButton.tonalIcon(
            onPressed: onEmergency,
            icon: const Icon(Icons.emergency_share, size: 18),
            label: const Text('Panggil Darurat'),
          ),
        ],
      ),
    );
  }
}

class _IncidentListTile extends StatelessWidget {
  final Incident incident;
  final IncidentPriority? priority;
  final VoidCallback onAcknowledge;

  const _IncidentListTile({
    required this.incident,
    required this.priority,
    required this.onAcknowledge,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rawColor = priority?.color;
    final priorityColor = (rawColor != null && rawColor.length == 7)
        ? Color(int.parse(rawColor.replaceFirst('#', '0xFF'), radix: 16))
        : Colors.red;

    return Padding(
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
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: priorityColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  priority?.name ?? 'URGENT',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: priorityColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(incident.description),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.schedule,
                size: 14,
                color: Colors.grey[600],
              ),
              const SizedBox(width: 4),
              Text(
                _formatTime(incident.receivedAtServer ??
                    incident.reportedAtDevice ??
                    DateTime.now()),
                style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
              ),
              const Spacer(),
              FilledButton(
                onPressed: onAcknowledge,
                style: FilledButton.styleFrom(
                  backgroundColor: priorityColor,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
                child: const Text('Konfirmasi'),
              ),
            ],
          ),
        ],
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
