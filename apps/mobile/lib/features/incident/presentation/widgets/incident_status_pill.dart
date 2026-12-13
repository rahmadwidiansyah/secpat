import 'package:flutter/material.dart';

import 'package:secpat_mobile/core/theme/app_theme.dart';

/// Indonesian label plus a consistent color for every incident status.
///
/// The colors follow the dashboard: waiting is neutral, accepted is blue,
/// in progress is amber, finished is green, and rejected is red.
String incidentStatusLabel(String status) => switch (status) {
  'submitted' => 'Terkirim',
  'acknowledged' || 'verified' => 'Diterima',
  'in_progress' => 'Dalam proses',
  'resolved' => 'Selesai',
  'closed' => 'Ditutup',
  'rejected' => 'Ditolak',
  _ => 'Terkirim',
};

Color incidentStatusColor(String status, GlassColors glass) => switch (status) {
  'acknowledged' || 'verified' => glass.accentText,
  'in_progress' => glass.warning,
  'resolved' => glass.success,
  'closed' => glass.textMuted,
  'rejected' => glass.danger,
  _ => glass.textSecondary,
};

/// Compact colored status badge used by the incident list, history, and detail.
class IncidentStatusPill extends StatelessWidget {
  const IncidentStatusPill({
    super.key,
    required this.status,
    this.urgent = false,
    this.fontSize = 9.5,
  });

  final String status;
  final bool urgent;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final color = urgent
        ? glass.danger
        : incidentStatusColor(status, glass);
    final label = urgent ? 'DARURAT' : incidentStatusLabel(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.38)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
