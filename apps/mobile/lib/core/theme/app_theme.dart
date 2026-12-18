import 'package:flutter/material.dart';

/// Glass palette and semantic colors from the TVRI Security mobile design.
@immutable
class GlassColors extends ThemeExtension<GlassColors> {
  final Color canvas;
  final Color card;
  final Color elevated;
  final Color nav;
  final Color sheet;
  final Color input;
  final Color hover;
  final Color border;
  final Color borderStrong;
  final Color specular;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color success;
  final Color successBg;
  final Color successBorder;
  final Color danger;
  final Color dangerBg;
  final Color dangerBorder;
  final Color warning;
  final Color warningBg;
  final Color warningBorder;
  final Color shadow;
  final Color accent;
  final Color accentText;
  final Color accentSoft;
  final Color accentBorder;

  const GlassColors({
    required this.canvas,
    required this.card,
    required this.elevated,
    required this.nav,
    required this.sheet,
    required this.input,
    required this.hover,
    required this.border,
    required this.borderStrong,
    required this.specular,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.success,
    required this.successBg,
    required this.successBorder,
    required this.danger,
    required this.dangerBg,
    required this.dangerBorder,
    required this.warning,
    required this.warningBg,
    required this.warningBorder,
    required this.shadow,
    required this.accent,
    required this.accentText,
    required this.accentSoft,
    required this.accentBorder,
  });

  static const dark = GlassColors(
    canvas: Color(0xFF090C12),
    card: Color(0xCC121722),
    elevated: Color(0xE619202E),
    nav: Color(0xE60D111A),
    sheet: Color(0xF50F131C),
    input: Color(0xBF1C2332),
    hover: Color(0xD9263044),
    border: Color(0x17FFFFFF),
    borderStrong: Color(0x29FFFFFF),
    specular: Color(0x1AFFFFFF),
    textPrimary: Color(0xFFFAFAFA),
    textSecondary: Color(0xFFA1A1AA),
    textMuted: Color(0xFF8A8A93),
    success: Color(0xFF22C55E),
    successBg: Color(0x2422C55E),
    successBorder: Color(0x4D22C55E),
    danger: Color(0xFFEF4444),
    dangerBg: Color(0x24EF4444),
    dangerBorder: Color(0x4DEF4444),
    warning: Color(0xFFF59E0B),
    warningBg: Color(0x24F59E0B),
    warningBorder: Color(0x4DF59E0B),
    shadow: Color(0x73000000),
    accent: Color(0xFF2563EB),
    accentText: Color(0xFF60A5FA),
    accentSoft: Color(0x292563EB),
    accentBorder: Color(0x593B82F6),
  );

  static const light = GlassColors(
    canvas: Color(0xFFF1F5F9),
    card: Color(0xB8FFFFFF),
    elevated: Color(0xDBFFFFFF),
    nav: Color(0xD1FFFFFF),
    sheet: Color(0xEBFAFAFC),
    input: Color(0xD1F4F4F6),
    hover: Color(0xBFE4E4E7),
    border: Color(0x1409090B),
    borderStrong: Color(0x2409090B),
    specular: Color(0xE6FFFFFF),
    textPrimary: Color(0xFF09090B),
    textSecondary: Color(0xFF52525B),
    textMuted: Color(0xFF63636B),
    success: Color(0xFF16A34A),
    successBg: Color(0x1F16A34A),
    successBorder: Color(0x4716A34A),
    danger: Color(0xFFDC2626),
    dangerBg: Color(0x1ADC2626),
    dangerBorder: Color(0x42DC2626),
    warning: Color(0xFFB45309),
    warningBg: Color(0x1FD97706),
    warningBorder: Color(0x42D97706),
    shadow: Color(0x1A09090B),
    accent: Color(0xFF1D4ED8),
    accentText: Color(0xFF1D4ED8),
    accentSoft: Color(0x1A1D4ED8),
    accentBorder: Color(0x401D4ED8),
  );

  @override
  GlassColors copyWith() => this;

  @override
  GlassColors lerp(GlassColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return GlassColors(
      canvas: mix(canvas, other.canvas),
      card: mix(card, other.card),
      elevated: mix(elevated, other.elevated),
      nav: mix(nav, other.nav),
      sheet: mix(sheet, other.sheet),
      input: mix(input, other.input),
      hover: mix(hover, other.hover),
      border: mix(border, other.border),
      borderStrong: mix(borderStrong, other.borderStrong),
      specular: mix(specular, other.specular),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      textMuted: mix(textMuted, other.textMuted),
      success: mix(success, other.success),
      successBg: mix(successBg, other.successBg),
      successBorder: mix(successBorder, other.successBorder),
      danger: mix(danger, other.danger),
      dangerBg: mix(dangerBg, other.dangerBg),
      dangerBorder: mix(dangerBorder, other.dangerBorder),
      warning: mix(warning, other.warning),
      warningBg: mix(warningBg, other.warningBg),
      warningBorder: mix(warningBorder, other.warningBorder),
      shadow: mix(shadow, other.shadow),
      accent: mix(accent, other.accent),
      accentText: mix(accentText, other.accentText),
      accentSoft: mix(accentSoft, other.accentSoft),
      accentBorder: mix(accentBorder, other.accentBorder),
    );
  }

  static GlassColors of(BuildContext context) =>
      Theme.of(context).extension<GlassColors>() ?? GlassColors.dark;
}

ThemeData buildAppTheme(Brightness brightness) {
  final glass =
      brightness == Brightness.dark ? GlassColors.dark : GlassColors.light;

  // Monochrome seed: the design uses white/black primaries plus semantic
  // green/red/amber, never a blue brand hue.
  final seed = ColorScheme.fromSeed(
    seedColor: glass.textPrimary,
    brightness: brightness,
  );
  final scheme = seed.copyWith(
    primary: glass.textPrimary,
    onPrimary: glass.canvas,
    primaryContainer: glass.elevated,
    onPrimaryContainer: glass.textPrimary,
    secondary: glass.textPrimary,
    onSecondary: glass.canvas,
    secondaryContainer: glass.input,
    onSecondaryContainer: glass.textPrimary,
    tertiary: glass.textPrimary,
    onTertiary: glass.canvas,
    tertiaryContainer: glass.input,
    onTertiaryContainer: glass.textPrimary,
    error: glass.danger,
    onError: Colors.white,
    errorContainer: glass.dangerBg,
    onErrorContainer: glass.danger,
    surface: glass.canvas,
    onSurface: glass.textPrimary,
    surfaceContainerHighest: glass.elevated,
    onSurfaceVariant: glass.textSecondary,
    outline: glass.border,
    outlineVariant: glass.border,
  );

  final base = ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    useMaterial3: true,
  );

  final text = base.textTheme.copyWith(
    headlineSmall: base.textTheme.headlineSmall?.copyWith(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.36,
      height: 1.25,
    ),
    titleLarge: base.textTheme.titleLarge?.copyWith(
      fontSize: 15,
      fontWeight: FontWeight.w600,
    ),
    titleMedium: base.textTheme.titleMedium?.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
    titleSmall: base.textTheme.titleSmall?.copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w600,
    ),
    bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 13.5),
    bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 12.5),
    bodySmall: base.textTheme.bodySmall?.copyWith(fontSize: 11.5),
    labelLarge: base.textTheme.labelLarge?.copyWith(
      fontSize: 12,
      fontWeight: FontWeight.w600,
    ),
  );

  return base.copyWith(
    scaffoldBackgroundColor: glass.canvas,
    extensions: [glass],
    textTheme: text.apply(
      bodyColor: glass.textPrimary,
      displayColor: glass.textPrimary,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: glass.canvas,
      foregroundColor: glass.textPrimary,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: glass.input,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      hintStyle: TextStyle(color: glass.textMuted, fontSize: 13),
      labelStyle: TextStyle(
        color: glass.textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: glass.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: glass.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: glass.textPrimary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: glass.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: glass.danger, width: 1.5),
      ),
      isDense: true,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: glass.textPrimary,
        foregroundColor: glass.canvas,
        disabledBackgroundColor: glass.input,
        disabledForegroundColor: glass.textMuted,
        minimumSize: const Size(0, 42),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: glass.input,
        foregroundColor: glass.textPrimary,
        side: BorderSide(color: glass.border),
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: glass.textSecondary,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: glass.textPrimary,
        backgroundColor: glass.input,
        minimumSize: const Size(34, 34),
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: glass.input,
      selectedColor: glass.elevated,
      side: BorderSide(color: glass.border),
      labelStyle: TextStyle(
        color: glass.textPrimary,
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: glass.success,
      linearTrackColor: glass.input,
      linearMinHeight: 5,
    ),
    dividerTheme: DividerThemeData(color: glass.border, thickness: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: glass.elevated,
      contentTextStyle: TextStyle(color: glass.textPrimary),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: glass.sheet,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: text.titleLarge,
      contentTextStyle: text.bodyMedium,
    ),
  );
}
