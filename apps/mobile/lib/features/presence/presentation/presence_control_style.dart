import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Shared visual language for the presence control in the drawer and the
/// slide action on the Tasks tab. Both controls represent the same state, so
/// they must not drift into different colors.
class PresenceControlStyle {
  const PresenceControlStyle({
    required this.track,
    required this.thumb,
    required this.border,
    required this.icon,
    required this.label,
  });

  final Color track;
  final Color thumb;
  final Color border;
  final Color icon;
  final Color label;
}

PresenceControlStyle presenceControlStyle(
  GlassColors glass, {
  required bool siaga,
}) {
  if (siaga) {
    return PresenceControlStyle(
      track: glass.successBg,
      thumb: glass.elevated,
      border: glass.successBorder,
      icon: glass.success,
      label: glass.textPrimary,
    );
  }

  return PresenceControlStyle(
    track: glass.accentSoft,
    thumb: glass.elevated,
    border: glass.accentBorder,
    icon: glass.accentText,
    label: glass.textPrimary,
  );
}
