import 'package:flutter/material.dart';

class IncidentInboxScreen extends StatefulWidget {
  const IncidentInboxScreen({super.key});

  @override
  State<IncidentInboxScreen> createState() => _IncidentInboxScreenState();
}

class _IncidentInboxScreenState extends State<IncidentInboxScreen> {
  final List<_UrgentIncident> _incidents = [
    _UrgentIncident(
      id: 'local-demo',
      title: 'Pohon tumbang di akses utama',
      location: 'Gedung Utama · Zona Timur',
      time: 'Baru saja',
      acknowledged: false,
    ),
  ];

  void _acknowledge(int index) {
    setState(() => _incidents[index].acknowledged = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Konfirmasi sudah dibaca tersimpan.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = _incidents.where((item) => !item.acknowledged).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Inbox Urgent')),
      body: active.isEmpty
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle_outline, size: 48),
                  SizedBox(height: 12),
                  Text('Tidak ada laporan urgent yang belum dibaca'),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: active.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = active[index];
                return Card(
                  shape: RoundedRectangleBorder(
                    side: const BorderSide(color: Color(0xFFB42318)),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.priority_high,
                              color: Color(0xFFB42318),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'URGENT',
                              style: TextStyle(
                                color: Color(0xFFB42318),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              item.time,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          item.title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(item.location),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => _acknowledge(
                            _incidents.indexOf(item),
                          ),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                          child: const Text('Konfirmasi Sudah Dibaca'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _UrgentIncident {
  final String id;
  final String title;
  final String location;
  final String time;
  bool acknowledged;

  _UrgentIncident({
    required this.id,
    required this.title,
    required this.location,
    required this.time,
    required this.acknowledged,
  });
}
