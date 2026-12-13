import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum AppStatus { success, warning, danger, info, neutral }

/// Status is always conveyed by icon + text + color, never color alone.
/// Styled like the HTML `.badge` (6px radius, 11px, tinted border).
class StatusChip extends StatelessWidget {
  final String label;
  final AppStatus status;
  final IconData? icon;

  const StatusChip({
    super.key,
    required this.label,
    this.status = AppStatus.neutral,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final (background, foreground, border, defaultIcon) = switch (status) {
      AppStatus.success => (
          glass.successBg,
          glass.success,
          glass.successBorder,
          Icons.check_circle_outline,
        ),
      AppStatus.warning => (
          glass.warningBg,
          glass.warning,
          glass.warningBorder,
          Icons.warning_amber_rounded,
        ),
      AppStatus.danger => (
          glass.dangerBg,
          glass.danger,
          glass.dangerBorder,
          Icons.error_outline,
        ),
      AppStatus.info => (
          glass.input,
          glass.textPrimary,
          glass.border,
          Icons.info_outline,
        ),
      AppStatus.neutral => (
          glass.input,
          glass.textSecondary,
          glass.border,
          Icons.circle_outlined,
        ),
    };

    return Semantics(
      label: '$label, status ${status.name}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: background,
          border: Border.all(color: border),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon ?? defaultIcon, size: 11, color: foreground),
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                color: foreground,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
