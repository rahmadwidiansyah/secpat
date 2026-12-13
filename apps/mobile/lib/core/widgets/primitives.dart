import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'glass_card.dart';

/// Uppercase section label from the HTML `.eyebrow`.
class Eyebrow extends StatelessWidget {
  final String text;

  const Eyebrow(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.63,
          color: GlassColors.of(context).textMuted,
        ),
      ),
    );
  }
}

/// 34x34 rounded-square icon container (`.squircle-icon`).
class SquircleIcon extends StatelessWidget {
  final IconData icon;
  final double size;

  const SquircleIcon(this.icon, {super.key, this.size = 34});

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: glass.input,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: glass.border),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: const Alignment(0, 0.4),
          colors: [glass.specular, glass.specular.withValues(alpha: 0)],
        ),
      ),
      child: Icon(icon, size: size * 0.5, color: glass.textPrimary),
    );
  }
}

enum BadgeTone { neutral, green, red, amber }

/// Small 6px-radius status badge (`.badge`).
class AppBadge extends StatelessWidget {
  final String label;
  final BadgeTone tone;
  final IconData? icon;
  final bool dot;

  const AppBadge(
    this.label, {
    super.key,
    this.tone = BadgeTone.neutral,
    this.icon,
    this.dot = false,
  });

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final (background, foreground, border) = switch (tone) {
      BadgeTone.green => (
          glass.successBg,
          glass.success,
          glass.successBorder,
        ),
      BadgeTone.red => (glass.dangerBg, glass.danger, glass.dangerBorder),
      BadgeTone.amber => (
          glass.warningBg,
          glass.warning,
          glass.warningBorder,
        ),
      BadgeTone.neutral => (glass.input, glass.textSecondary, glass.border),
    };

    return Semantics(
      label: label,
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
            if (dot) ...[
              Container(
                width: 6,
                height: 6,
                decoration:
                    BoxDecoration(color: foreground, shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
            ] else if (icon != null) ...[
              Icon(icon, size: 11, color: foreground),
              const SizedBox(width: 3),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact metric tile (`.kpi-box`).
class KpiBox extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const KpiBox({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    return GlassCard(
      radius: 10,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, color: glass.textMuted),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: valueColor ?? glass.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// 2-column menu tile (`.menu-tile`) used on the profile screen.
class MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  const MenuTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    return GlassCard(
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SquircleIcon(icon),
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: glass.textPrimary,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle!,
              style: TextStyle(fontSize: 11, color: glass.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

/// Custom switch matching `.switch-track` / `.switch-thumb`.
class GlassSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const GlassSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      toggled: value,
      label: 'Mode gelap',
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: Container(
          width: 48,
          height: 26,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: glass.input,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: glass.borderStrong),
          ),
          child: AnimatedAlign(
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            duration:
                reduceMotion ? Duration.zero : AppDuration.normal,
            curve: Curves.easeOutBack,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: glass.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
