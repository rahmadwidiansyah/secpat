import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';

import 'package:secpat_mobile/core/database/app_database.dart' show AppDatabase;
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/core/widgets/glass_card.dart';
import 'package:secpat_mobile/core/widgets/page_header.dart';
import 'package:secpat_mobile/core/widgets/primitives.dart';
import 'package:secpat_mobile/features/auth/domain/entities/user.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';
import 'package:secpat_mobile/features/incident/domain/repositories/incident_repository.dart';
import 'package:secpat_mobile/features/incident/domain/usecases/create_incident_usecase.dart';
import 'package:secpat_mobile/features/incident/presentation/widgets/incident_photo_section.dart';
import 'package:secpat_mobile/features/incident/presentation/widgets/incident_status_pill.dart';
import 'package:secpat_mobile/core/emergency/sos_action.dart';

class IncidentReportScreen extends StatefulWidget {
  const IncidentReportScreen({super.key, this.captureLocation});

  /// Test seam for the best-effort GPS capture. Production uses Geolocator.
  final Future<Position?> Function()? captureLocation;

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
  bool _photosBusy = false;
  List<IncidentPriority> _priorities = const [];
  List<Incident> _incidents = const [];
  List<IncidentPhotoParams> _photos = const [];
  String? _selectedPriorityId;
  List<(String, String)> _buildings = const [];
  List<(String, String, String)> _zones = const [];
  List<(String, String, String, int)> _floors = const [];
  List<(String, String, String, String)> _rooms = const [];
  String? _selectedBuildingId;
  String? _selectedZoneId;
  String? _selectedFloorId;
  String? _selectedRoomId;
  int _formRevision = 0;
  DateTime? _historyFrom;
  DateTime? _historyTo;
  bool _historyLoading = false;
  String? _historyError;
  String? _formError;
  StateSetter? _sheetSetState;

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
          : await repository.getIncidentHistory(userId: _user!.id);
      await _loadSiteData();
      if (!mounted) return;
      setState(() {
        _priorities = priorities;
        _incidents = incidents;
        _selectedPriorityId ??= priorities.isNotEmpty
            ? priorities.first.id
            : null;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  /// Buildings and zones come from the local master data. Absent (e.g. in a
  /// widget test without a database) the selectors simply stay hidden.
  Future<void> _loadSiteData() async {
    if (!mounted) return;
    try {
      final database = context.read<AppDatabase>();
      final buildings = await database.buildingsDao.getAllBuildings();
      final zones = await database.zonesDao.getAllZones();
      _buildings = [
        for (final building in buildings) (building.id, building.name),
      ];
      _zones = [
        for (final zone in zones) (zone.id, zone.name, zone.buildingId),
      ];
      final floors = <(String, String, String, int)>[];
      final rooms = <(String, String, String, String)>[];
      for (final building in buildings) {
        final buildingFloors = await database.buildingDirectoryDao
            .getFloorsByBuilding(building.id);
        for (final floor in buildingFloors) {
          floors.add((
            floor.id,
            floor.name,
            floor.buildingId,
            floor.floorNumber,
          ));
          final floorRooms = await database.buildingDirectoryDao
              .getRoomsByFloor(floor.id);
          for (final room in floorRooms) {
            rooms.add((room.id, room.name, room.floorId, room.roomCode));
          }
        }
      }
      _floors = floors;
      _rooms = rooms;
    } catch (_) {
      _buildings = const [];
      _zones = const [];
      _floors = const [];
      _rooms = const [];
    }
  }

  Future<Position?> _captureLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 3),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  void _refreshSheet() {
    _sheetSetState?.call(() {});
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final repository = context.read<IncidentRepository>();
    setState(() {
      _submitting = true;
      _formError = null;
    });
    _refreshSheet();
    try {
      final position = await (widget.captureLocation?.call() ?? _captureLocation());
      await CreateIncidentUseCase(repository)(
        CreateIncidentParams(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          priorityId: _selectedPriorityId ?? '',
          reporterUserId: _user?.id ?? 'current-user',
          buildingId: _selectedBuildingId,
          zoneId: _selectedZoneId,
          roomId: _selectedRoomId,
          latitude: position?.latitude,
          longitude: position?.longitude,
          gpsAccuracyM: position?.accuracy,
          occurredAtDevice: DateTime.now().toUtc(),
          photos: _photos,
        ),
      );
      _titleController.clear();
      _descriptionController.clear();
      _photos = [];
      _formRevision++;
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _formError = 'Gagal menyimpan laporan: $error');
      _refreshSheet();
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
        _refreshSheet();
      }
    }
  }

  Future<void> _openReportSheet() async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      sheetAnimationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            _sheetSetState = setSheetState;
            final glass = GlassColors.of(sheetContext);
            final insets = MediaQuery.of(sheetContext).viewInsets.bottom;

            return Padding(
              padding: EdgeInsets.only(bottom: insets),
              child: SafeArea(
                top: true,
                child: Container(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(sheetContext).size.height * 0.88,
                  ),
                  decoration: BoxDecoration(
                    color: glass.sheet,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    border: Border(top: BorderSide(color: glass.borderStrong)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 38,
                              height: 4,
                              margin: const EdgeInsets.only(bottom: 14),
                              decoration: BoxDecoration(
                                color: glass.textMuted.withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Laporkan Insiden',
                                    style: Theme.of(sheetContext)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontSize: 17),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Tutup',
                                  onPressed: () =>
                                      Navigator.of(sheetContext).pop(false),
                                  icon: const Icon(Icons.close, size: 18),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Flexible(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildReportForm(),
                              if (_formError != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: Text(
                                    _formError!,
                                    style: TextStyle(
                                      color: Theme.of(sheetContext)
                                          .colorScheme
                                          .error,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () =>
                                    Navigator.of(sheetContext).pop(false),
                                child: const Text('Batal'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: FilledButton.icon(
                                onPressed: _submitting || _photosBusy || _priorities.isEmpty
                                    ? null
                                    : _submit,
                                icon: _submitting || _photosBusy
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.send, size: 16),
                                label: const Text('Simpan Laporan'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    _sheetSetState = null;
    if (!mounted) return;
    if (saved == true) {
      _titleController.clear();
      _descriptionController.clear();
      _photos = const [];
      _formRevision++;
      setState(() {});
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Laporan tersimpan lokal, akan tersinkron saat online'),
        ),
      );
    }
  }

  Widget _sectionLabel(String text) {
    final glass = GlassColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text.toUpperCase(),
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: glass.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _buildReportForm() {
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        children: [
          _sectionLabel('Detail kejadian'),
          TextFormField(
            controller: _titleController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Judul Temuan *'),
            validator: (value) => (value == null || value.trim().isEmpty)
                ? 'Judul wajib diisi'
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _descriptionController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Deskripsi Kejadian *',
            ),
            validator: (value) => (value == null || value.trim().isEmpty)
                ? 'Deskripsi wajib diisi'
                : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _selectedPriorityId,
            decoration: const InputDecoration(labelText: 'Tingkat Prioritas'),
            items: [
              for (final priority in _priorities)
                DropdownMenuItem(
                  value: priority.id,
                  child: Text(priority.name),
                ),
            ],
            onChanged: (value) {
              setState(() => _selectedPriorityId = value);
              _refreshSheet();
            },
          ),
          if (_priorities.isEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () async {
                  await _loadData();
                  _refreshSheet();
                },
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Muat ulang prioritas'),
              ),
            ),
          if (_priorities.isEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Prioritas belum tersinkron. Tarik data saat online.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ),
          _sectionLabel('Lokasi'),
          if (_buildings.isNotEmpty) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedBuildingId,
              decoration: const InputDecoration(labelText: 'Gedung (opsional)'),
              items: [
                const DropdownMenuItem(value: '', child: Text('Batal')),
                for (final (id, name) in _buildings)
                  DropdownMenuItem(value: id, child: Text(name)),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedBuildingId = value?.isEmpty == true ? null : value;
                  _selectedZoneId = null;
                  _selectedFloorId = null;
                  _selectedRoomId = null;
                });
                _refreshSheet();
              },
            ),
          ],
          if (_zones.isNotEmpty && _selectedBuildingId != null) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedZoneId,
              decoration: const InputDecoration(labelText: 'Zona (opsional)'),
              items: [
                for (final (id, name, buildingId) in _zones)
                  if (buildingId == _selectedBuildingId)
                    DropdownMenuItem(value: id, child: Text(name)),
              ],
              onChanged: (value) {
                setState(() => _selectedZoneId = value);
                _refreshSheet();
              },
            ),
          ],
          if (_floors.isNotEmpty && _selectedBuildingId != null) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedFloorId,
              decoration: const InputDecoration(labelText: 'Lantai (opsional)'),
              items: [
                const DropdownMenuItem(value: '', child: Text('Batal')),
                for (final (id, name, buildingId, number) in _floors)
                  if (buildingId == _selectedBuildingId)
                    DropdownMenuItem(value: id, child: Text('$number · $name')),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedFloorId = value?.isEmpty == true ? null : value;
                  _selectedRoomId = null;
                });
                _refreshSheet();
              },
            ),
          ],
          if (_rooms.isNotEmpty && _selectedFloorId != null) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedRoomId,
              decoration: const InputDecoration(
                labelText: 'Ruangan (opsional)',
              ),
              items: [
                const DropdownMenuItem(value: '', child: Text('Batal')),
                for (final (id, name, floorId, code) in _rooms)
                  if (floorId == _selectedFloorId)
                    DropdownMenuItem(value: id, child: Text('$code · $name')),
              ],
              onChanged: (value) {
                setState(
                  () => _selectedRoomId = value?.isEmpty == true ? null : value,
                );
                _refreshSheet();
              },
            ),
          ],
          const SizedBox(height: 12),
          _sectionLabel('Bukti foto'),
          IncidentPhotoSection(
            key: ValueKey('photos-${_formRevision}'),
            onPhotosChanged: (photos) => _photos = photos,
            onBusyChanged: (busy) => setState(() => _photosBusy = busy),
            maxPhotos: 5,
            initialPhotos: _photos,
          ),
        ],
      ),
    );
  }

  Future<void> _pickHistoryDate({required bool from}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: (from ? _historyFrom : _historyTo) ?? now,
      firstDate: DateTime(2020),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      if (from) {
        _historyFrom = picked;
      } else {
        _historyTo = picked;
      }
    });
  }

  Future<void> _loadHistory() async {
    final user = _user;
    if (user == null) return;
    setState(() {
      _historyLoading = true;
      _historyError = null;
    });
    try {
      final incidents = await context
          .read<IncidentRepository>()
          .getIncidentHistory(
            userId: user.id,
            from: _historyFrom,
            to: _historyTo,
          );
      if (!mounted) return;
      setState(() {
        _incidents = incidents;
        _historyLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _historyError = 'Tidak bisa memuat riwayat. Coba lagi saat online.';
        _historyLoading = false;
      });
    }
  }

  String _shortDate(DateTime value) =>
      MaterialLocalizations.of(context).formatCompactDate(value);

  IncidentPriority? _priorityFor(Incident incident) {
    for (final priority in _priorities) {
      if (priority.id == incident.priorityId) return priority;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    if (_loading) {
      return Scaffold(
        backgroundColor: glass.canvas,
        body: const SafeArea(child: Center(child: CircularProgressIndicator())),
      );
    }

    return Scaffold(
      backgroundColor: glass.canvas,
      body: SafeArea(
        child: Column(
          children: [
            PageHeader(
              title: 'Laporan Insiden',
              subtitle: 'Buat laporan dan pantau statusnya',
              actions: [
                IconButton(
                  tooltip: 'Panggil Darurat',
                  onPressed: () => showSosAction(context),
                  icon: const Icon(Icons.phone_in_talk, size: 18),
                ),
              ],
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _openReportSheet,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Buat Laporan'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildKpiRow(),
                  const SizedBox(height: 20),
                  const Divider(),
                  const Eyebrow('Riwayat Laporan'),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickHistoryDate(from: true),
                          icon: const Icon(Icons.calendar_today, size: 16),
                          label: Text(
                            _historyFrom == null
                                ? 'Dari tanggal'
                                : _shortDate(_historyFrom!),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickHistoryDate(from: false),
                          icon: const Icon(Icons.event, size: 16),
                          label: Text(
                            _historyTo == null
                                ? 'Sampai tanggal'
                                : _shortDate(_historyTo!),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: _historyLoading ? null : _loadHistory,
                        icon: const Icon(Icons.filter_alt_outlined, size: 18),
                        label: const Text('Terapkan filter'),
                      ),
                      if (_historyFrom != null || _historyTo != null)
                        TextButton(
                          onPressed: _historyLoading
                              ? null
                              : () {
                                  setState(() {
                                    _historyFrom = null;
                                    _historyTo = null;
                                  });
                                  _loadHistory();
                                },
                          child: const Text('Reset'),
                        ),
                    ],
                  ),
                  if (_historyLoading) const LinearProgressIndicator(),
                  if (_historyError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        _historyError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  if (_incidents.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('Belum ada laporan'),
                    )
                  else
                    for (final incident in _incidents)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: GlassCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 2,
                          ),
                          child: _IncidentHistoryTile(
                            incident: incident,
                            priority: _priorityFor(incident),
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiRow() {
    final glass = GlassColors.of(context);
    final total = _incidents.length;
    final inProgress = _incidents
        .where((incident) => incident.status == 'in_progress')
        .length;
    final urgent = _incidents
        .where((incident) => _priorityFor(incident)?.code == 'urgent')
        .length;

    Widget box(String label, int value, Color color) => Expanded(
      child: KpiBox(label: label, value: '$value', valueColor: color),
    );

    return Row(
      children: [
        box('Total Laporan', total, glass.textPrimary),
        const SizedBox(width: 8),
        box('Dalam Proses', inProgress, glass.warning),
        const SizedBox(width: 8),
        box('Darurat', urgent, glass.danger),
      ],
    );
  }
}

class _IncidentHistoryTile extends StatelessWidget {
  final Incident incident;
  final IncidentPriority? priority;

  const _IncidentHistoryTile({required this.incident, required this.priority});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final timestamp = incident.reportedAtDevice ?? incident.occurredAtDevice;
    final stamp = timestamp == null
        ? null
        : DateFormat('dd/MM/yyyy HH:mm').format(timestamp.toLocal());
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(incident.title),
      subtitle: Row(
        children: [
          IncidentStatusPill(status: incident.status),
          if (stamp != null) ...[
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                stamp,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ],
      ),
      trailing: AppBadge(
        priority?.name ?? 'Laporan',
        tone: switch (priority?.code) {
          'urgent' => BadgeTone.red,
          'high' || 'medium' => BadgeTone.amber,
          _ => BadgeTone.neutral,
        },
      ),
    );
  }
}
