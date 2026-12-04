import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Light and dark themes for every VIZO app.
abstract final class VizoTheme {
  /// [fontFamily] is left to the platform default for now (SF Arabic on iOS,
  /// Noto Sans Arabic on Android). A bundled brand font will be added once
  /// the brand identity is approved.
  static ThemeData light({String? fontFamily}) =>
      _build(Brightness.light, fontFamily);

  static ThemeData dark({String? fontFamily}) =>
      _build(Brightness.dark, fontFamily);

  static ThemeData _build(Brightness brightness, String? fontFamily) {
    final isLight = brightness == Brightness.light;
    final scheme = ColorScheme.fromSeed(
      seedColor: VizoColors.ink,
      brightness: brightness,
      secondary: VizoColors.gold,
      error: VizoColors.danger,
    );

    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(VizoRadii.md),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: isLight ? VizoColors.sand : VizoColors.night,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: isLight ? VizoColors.sand : VizoColors.night,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VizoRadii.lg),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: rounded,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: rounded,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: VizoSpacing.md,
          vertical: VizoSpacing.sm,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(VizoRadii.md),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        indicatorColor: scheme.secondaryContainer,
      ),
    );
  }
}
