import 'package:material_ui/material_ui.dart';

/// Mallow's design tokens. The same palette as the marketing page:
/// muted sage and olive paper tones with a single lemon-yellow accent.
abstract final class MallowColors {
  static const ink = Color(0xFF1D1D1B);
  static const inkSoft = Color(0xFF5A5B48);
  static const inkMuted = Color(0xFF55564B);
  static const inkFaint = Color(0xFF76785E);
  static const paper = Color(0xFFF6F7F4);
  static const surface = Color(0xFFDBDBCF);
  static const surfaceHi = Color(0xFFE4E4D9);
  static const sunken = Color(0xFFE3E5D8);
  static const action = Color(0xFF45502B);
  static const accent = Color(0xFFFEE951);
  static const night = Color(0xFF1D1D1B);
  static const nightSoft = Color(0xFF2B2C22);
  static const cream = Color(0xFFF2F2ED);
  static const border = Color(0x1A686E4E); // rgba(104,110,78,.10)
  static const rule = Color(0x121D1D1B); // rgba(29,29,27,.07)
  static const danger = Color(0xFF6B3A2E);
  static const whitePure = Color(0xFFFFFFFF);
}

abstract final class MallowText {
  static FontWeight _fw(int weight) {
    final index = ((weight / 100).round() - 1).clamp(0, 8);
    return FontWeight.values[index];
  }

  /// Figtree display style. Tracking is -0.035em unless overridden.
  static TextStyle display({
    double size = 28,
    int weight = 600,
    Color color = MallowColors.ink,
    double height = 1.05,
    double tracking = -0.035,
    TextDecoration? decoration,
  }) {
    return TextStyle(
      fontFamily: 'Figtree',
      fontSize: size,
      height: height,
      color: color,
      fontWeight: _fw(weight),
      fontVariations: [FontVariation('wght', weight.toDouble())],
      letterSpacing: size * tracking,
      decoration: decoration,
    );
  }

  /// Inter body style, 16 / 24 at the default reading size.
  static TextStyle body({
    double size = 16,
    int weight = 450,
    Color color = MallowColors.inkSoft,
    double? height,
    double tracking = -0.005,
    TextDecoration? decoration,
  }) {
    return TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      height: height ?? (size >= 16 ? 1.5 : 1.4),
      color: color,
      fontWeight: _fw(weight),
      fontVariations: [FontVariation('wght', weight.toDouble())],
      letterSpacing: size * tracking,
      decoration: decoration,
    );
  }

  /// 11px tracked uppercase eyebrow, used with a 40px rule on the web.
  static TextStyle eyebrow({Color color = MallowColors.inkFaint}) {
    return body(
      size: 10,
      weight: 600,
      color: color,
      height: 1.1,
      tracking: 0.12,
    );
  }
}

abstract final class MallowShadows {
  static const float = <BoxShadow>[
    BoxShadow(color: Color(0x291D1D1B), blurRadius: 3, offset: Offset(0, 2)),
    BoxShadow(color: Color(0x3D1D1D1B), blurRadius: 80, offset: Offset(0, 40)),
    BoxShadow(color: Color(0x38FFFFFF), blurRadius: 1, offset: Offset(0, -1)),
  ];

  static const card = <BoxShadow>[
    BoxShadow(color: Color(0x0F1D1D1B), blurRadius: 14, offset: Offset(0, 6)),
    BoxShadow(color: Color(0x0A1D1D1B), blurRadius: 2, offset: Offset(0, 1)),
  ];

  static const soft = <BoxShadow>[
    BoxShadow(color: Color(0x0D1D1D1B), blurRadius: 10, offset: Offset(0, 4)),
  ];
}

ThemeData buildMallowTheme() {
  const scheme = ColorScheme.light(
    primary: MallowColors.ink,
    onPrimary: MallowColors.paper,
    primaryContainer: MallowColors.surface,
    onPrimaryContainer: MallowColors.ink,
    secondary: MallowColors.action,
    onSecondary: MallowColors.paper,
    secondaryContainer: MallowColors.sunken,
    onSecondaryContainer: MallowColors.ink,
    tertiary: MallowColors.accent,
    onTertiary: MallowColors.ink,
    tertiaryContainer: MallowColors.accent,
    onTertiaryContainer: MallowColors.ink,
    surface: MallowColors.paper,
    onSurface: MallowColors.ink,
    onSurfaceVariant: MallowColors.inkSoft,
    surfaceContainerLowest: Color(0xFFFBFCF9),
    surfaceContainerLow: Color(0xFFF3F4EF),
    surfaceContainer: Color(0xFFEEF0E8),
    surfaceContainerHigh: Color(0xFFE9EBDF),
    surfaceContainerHighest: MallowColors.sunken,
    error: MallowColors.danger,
    onError: MallowColors.paper,
    outline: MallowColors.inkFaint,
    outlineVariant: MallowColors.surface,
    shadow: MallowColors.ink,
    scrim: MallowColors.ink,
    inverseSurface: MallowColors.ink,
    onInverseSurface: MallowColors.paper,
    inversePrimary: MallowColors.accent,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: scheme,
    scaffoldBackgroundColor: MallowColors.paper,
    canvasColor: MallowColors.paper,
    fontFamily: 'Inter',
    splashFactory: InkRipple.splashFactory,
    visualDensity: VisualDensity.standard,
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      fontFamily: 'Inter',
      bodyColor: MallowColors.ink,
      displayColor: MallowColors.ink,
    ).copyWith(
      bodyMedium: MallowText.body(),
      bodyLarge: MallowText.body(size: 16, color: MallowColors.ink),
      titleLarge: MallowText.display(size: 24),
      labelLarge: MallowText.body(size: 15, weight: 600, color: MallowColors.ink),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: MallowColors.action,
      selectionColor: Color(0x66FEE951),
      selectionHandleColor: MallowColors.action,
    ),
    dividerTheme: const DividerThemeData(
      color: MallowColors.rule,
      thickness: 1,
      space: 1,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      modalBackgroundColor: Colors.transparent,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: MallowColors.paper,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: MallowText.display(size: 22),
      contentTextStyle: MallowText.body(size: 15, color: MallowColors.inkSoft),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: MallowColors.paper,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: MallowColors.paper,
      headerForegroundColor: MallowColors.ink,
      dividerColor: MallowColors.rule,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: MallowColors.paper,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: MallowColors.ink,
      contentTextStyle: MallowText.body(size: 14, weight: 500, color: MallowColors.cream),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      insetPadding: const EdgeInsets.fromLTRB(18, 0, 18, 96),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0x24F2F2ED)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: MallowColors.surface.withValues(alpha: 0.72),
      hintStyle: MallowText.body(size: 16, weight: 450, color: MallowColors.inkFaint),
      labelStyle: MallowText.body(size: 14, weight: 500, color: MallowColors.inkSoft),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: MallowColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: MallowColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: MallowColors.action, width: 1.6),
      ),
    ),
  );
}

/// Builds an icon colour that keeps [MallowIcon] tintable.
ColorFilter mallowTint(Color color) => ColorFilter.mode(color, BlendMode.srcIn);
