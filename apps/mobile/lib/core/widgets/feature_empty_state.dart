import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'glass_card.dart';

/// Empty state shared by operational screens. Unlike a bare sentence, it
/// names the surface, explains why it can be empty, and can offer the next
/// action without pretending data exists.
class FeatureEmptyState extends StatelessWidget {
  const FeatureEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);

    return GlassCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: glass.accentSoft,
              shape: BoxShape.circle,
              border: Border.all(color: glass.accentBorder),
            ),
            child: Icon(icon, size: 26, color: glass.accentText),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: glass.textPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: glass.textSecondary,
              fontSize: 11.5,
              height: 1.35,
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: 12),
            action!,
          ],
        ],
      ),
    );
  }
}
