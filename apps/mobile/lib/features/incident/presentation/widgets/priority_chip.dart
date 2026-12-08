import 'package:flutter/material.dart';

class PriorityChip extends StatelessWidget {
  final String label;
  final String? colorHex;

  const PriorityChip({super.key, required this.label, this.colorHex});

  Color get _color {
    final raw = colorHex;
    if (raw != null && raw.length == 7 && raw.startsWith('#')) {
      return Color(int.parse('FF${raw.substring(1)}', radix: 16));
    }
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    final color = _color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}
