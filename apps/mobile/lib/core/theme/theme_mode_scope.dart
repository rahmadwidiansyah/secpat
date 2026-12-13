import 'package:flutter/material.dart';

/// Exposes the app-level theme override to deeply nested screens.
class ThemeModeScope extends InheritedWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onChanged;

  const ThemeModeScope({
    super.key,
    required this.themeMode,
    required this.onChanged,
    required super.child,
  });

  static ThemeModeScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ThemeModeScope>();

  @override
  bool updateShouldNotify(ThemeModeScope oldWidget) =>
      oldWidget.themeMode != themeMode;
}
