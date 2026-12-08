import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_session.dart';

class DutySessionCard extends StatelessWidget {
  const DutySessionCard({super.key, required this.session});

  final DutySession session;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.circle, size: 12, color: colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Tugas Aktif',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _InfoRow(label: 'ID Sesi', value: session.id),
            _InfoRow(
              label: 'Mulai (Perangkat)',
              value: _formatDateTime(session.checkInDeviceAt),
            ),
            if (session.checkInServerAt != null)
              _InfoRow(
                label: 'Mulai (Server)',
                value: _formatDateTime(session.checkInServerAt),
              ),
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return '-';
    return DateFormat('dd MMM yyyy, HH:mm:ss').format(dateTime.toLocal());
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value ?? '-',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
