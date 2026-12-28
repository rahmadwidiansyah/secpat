import 'package:flutter/material.dart';
import 'package:secpat_mobile/core/utils/indonesian_date.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_session.dart';
import 'package:secpat_mobile/core/widgets/glass_card.dart';
import 'package:secpat_mobile/core/widgets/primitives.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';

class DutySessionCard extends StatelessWidget {
  const DutySessionCard({super.key, required this.session});

  final DutySession session;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Eyebrow('Sesi Tugas Aktif'),
          const SizedBox(height: 10),
          const AppBadge(
            'Tugas Aktif',
            tone: BadgeTone.green,
            dot: true,
          ),
          const SizedBox(height: 14),
          _InfoRow(
            label: 'Status',
            value: session.status == 'active' ? 'Aktif' : session.status,
          ),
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
    );
  }

  String _formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return '-';
    return formatIndonesianDate(
      dateTime.toLocal(),
      pattern: 'dd MMM yyyy, HH:mm:ss',
    );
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
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: GlassColors.of(context).textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value ?? '-',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
