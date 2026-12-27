import 'package:flutter/material.dart';

import 'package:secpat_mobile/core/theme/app_theme.dart';

class PriorityChip extends StatelessWidget {
  final String label;
  final String? colorHex;

  const PriorityChip({super.key, required this.label, this.colorHex});

  Color? get _color {
    final raw = colorHex;
    if (raw != null && raw.length == 7 && raw.startsWith('#')) {
      final value = int.tryParse('FF${raw.substring(1)}', radix: 16);
      if (value != null) return Color(value);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final isUrgent =
        label.toUpperCase().contains('URGENT') ||
        label.toLowerCase().contains('darurat');
    final color = _color ?? (isUrgent ? glass.danger : glass.textSecondary);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: (_color ?? (isUrgent ? glass.danger : null))
                ?.withValues(alpha: 0.12) ??
            glass.card,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: (_color ?? (isUrgent ? glass.danger : null))
                  ?.withValues(alpha: 0.28) ??
              glass.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 8, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
