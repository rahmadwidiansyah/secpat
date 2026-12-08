import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import 'package:secpat_mobile/core/emergency/emergency_call_helper.dart';
import 'package:secpat_mobile/features/auth/domain/entities/user.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';
import 'package:secpat_mobile/features/incident/domain/repositories/incident_repository.dart';
import 'package:secpat_mobile/features/incident/domain/usecases/create_incident_usecase.dart';
import 'package:secpat_mobile/features/incident/presentation/widgets/incident_photo_section.dart';
import 'package:secpat_mobile/features/incident/presentation/widgets/priority_chip.dart';

class IncidentReportScreen extends StatefulWidget {
  const IncidentReportScreen({super.key});

  @override
  State<IncidentReportScreen> createState() => _IncidentReportScreenState();
}

class _IncidentReportScreenState extends State<IncidentReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  User? _user;
  bool _initialized = false;
  bool _loading = true;
  bool _submitting = false;
  List<IncidentPriority> _priorities = const [];
  List<Incident> _incidents = const [];
  List<IncidentPhotoParams> _photos = const [];
  String? _selectedPriorityId;
  int _formRevision = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;

    final authState = context.read<AuthBloc>().state;
    if (authState is Authenticated) {
      _user = authState.user;
    }
    _initialized = true;
    _loadData();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final repository = context.read<IncidentRepository>();
    try {
      final priorities = await repository.getPriorities();
      final incidents = _user == null
          ? <Incident>[]
          : await repository.getMyIncidents(_user!.id);
      if (!mounted) return;
      setState(() {
        _priorities = priorities;
        _incidents = incidents;
        _selectedPriorityId ??=
            priorities.isNotEmpty ? priorities.first.id : null;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final repository = context.read<IncidentRepository>();
    setState(() => _submitting = true);
    try {
      await CreateIncidentUseCase(repository)(
        CreateIncidentParams(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          priorityId: _selectedPriorityId ?? '',
          reporterUserId: _user?.id ?? 'current-user',
          occurredAtDevice: DateTime.now().toUtc(),
          photos: _photos,
        ),
      );
      _titleController.clear();
      _descriptionController.clear();
      _photos = [];
      _formRevision++;
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Laporan tersimpan lokal, akan tersinkron saat online'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan laporan: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  IncidentPriority? _priorityFor(Incident incident) {
    for (final priority in _priorities) {
      if (priority.id == incident.priorityId) return priority;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Laporkan Insiden',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _titleController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Judul',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    (value == null || value.trim().isEmpty)
                        ? 'Judul wajib diisi'
                        : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    (value == null || value.trim().isEmpty)
                        ? 'Deskripsi wajib diisi'
                        : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedPriorityId,
                decoration: const InputDecoration(
                  labelText: 'Prioritas',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final priority in _priorities)
                    DropdownMenuItem(
                      value: priority.id,
                      child: Text(priority.name),
                    ),
                ],
                onChanged: (value) {
                  setState(() => _selectedPriorityId = value);
                },
              ),
              const SizedBox(height: 12),
              IncidentPhotoSection(
                key: ValueKey('photos-${_formRevision}'),
                onPhotosChanged: (photos) => _photos = photos,
                maxPhotos: 3,
                initialPhotos: _photos,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _submitting ? null : _submit,
          icon: _submitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.send),
          label: const Text('Simpan Laporan'),
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          onPressed: () => EmergencyCallHelper().showAndCall(context),
          icon: const Icon(Icons.emergency_share),
          label: const Text('Panggil Darurat'),
        ),
        const SizedBox(height: 24),
        const Divider(),
        Text(
          'Riwayat Laporan',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (_incidents.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('Belum ada laporan'),
          )
        else
          for (final incident in _incidents)
            _IncidentHistoryTile(
              incident: incident,
              priority: _priorityFor(incident),
            ),
      ],
    );
  }
}

class _IncidentHistoryTile extends StatelessWidget {
  final Incident incident;
  final IncidentPriority? priority;

  const _IncidentHistoryTile({
    required this.incident,
    required this.priority,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final timestamp = incident.reportedAtDevice ?? incident.occurredAtDevice;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(incident.title),
      subtitle: Text(
        timestamp == null
            ? incident.status
            : '${incident.status} • '
                '${DateFormat('dd/MM/yyyy HH:mm').format(timestamp.toLocal())}',
        style: theme.textTheme.bodySmall,
      ),
      trailing: PriorityChip(
        label: priority?.name ?? 'Laporan',
        colorHex: priority?.color,
      ),
    );
  }
}
