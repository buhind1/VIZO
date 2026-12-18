import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Light and dark themes for every VIZO app.
abstract final class VizoTheme {
  static ThemeData light() => _build(_lightScheme);

  static ThemeData dark() => _build(_darkScheme);

  static final ColorScheme _lightScheme = ColorScheme.fromSeed(
    seedColor: VizoColors.orange,
    brightness: Brightness.light,
    primary: VizoColors.charcoal,
    onPrimary: Colors.white,
    secondary: VizoColors.orange,
    onSecondary: VizoColors.text,
    secondaryContainer: VizoColors.peach,
    onSecondaryContainer: VizoColors.text,
    tertiaryContainer: VizoColors.peach,
    onTertiaryContainer: VizoColors.text,
    surface: VizoColors.cream,
    onSurface: VizoColors.text,
    onSurfaceVariant: VizoColors.textMuted,
    surfaceContainerLowest: VizoColors.surface,
    surfaceContainerLow: VizoColors.surface,
    outline: VizoColors.textMuted,
    outlineVariant: VizoColors.border,
    error: VizoColors.danger,
  );

  static final ColorScheme _darkScheme = ColorScheme.fromSeed(
    seedColor: VizoColors.orange,
    brightness: Brightness.dark,
    primary: VizoColors.orange,
    onPrimary: VizoColors.text,
    secondary: VizoColors.orange,
    onSecondary: VizoColors.text,
    secondaryContainer: const Color(0xFF4A3020),
    onSecondaryContainer: VizoColors.nightText,
    tertiaryContainer: const Color(0xFF4A3020),
    onTertiaryContainer: VizoColors.nightText,
    surface: VizoColors.nightBackground,
    onSurface: VizoColors.nightText,
    onSurfaceVariant: VizoColors.nightTextMuted,
    surfaceContainerLowest: VizoColors.nightSurface,
    surfaceContainerLow: VizoColors.nightSurface,
    outline: VizoColors.nightTextMuted,
    outlineVariant: VizoColors.nightBorder,
    error: const Color(0xFFF2B8B5),
  );

  static ThemeData _build(ColorScheme scheme) {
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(VizoRadii.md),
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: VizoTypography.fontFamily,
    ).textTheme;
    // A calmer, more compact scale than Material's defaults.
    final textTheme = base.copyWith(
      headlineMedium: base.headlineMedium?.copyWith(
        fontSize: 26,
        fontWeight: FontWeight.w700,
      ),
      headlineSmall: base.headlineSmall?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
      ),
      titleLarge: base.titleLarge?.copyWith(
        fontSize: 19,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: base.titleMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
      titleSmall: base.titleSmall?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: base.bodyLarge?.copyWith(fontSize: 15),
      bodyMedium: base.bodyMedium?.copyWith(fontSize: 14),
      bodySmall: base.bodySmall?.copyWith(fontSize: 12.5),
      labelLarge: base.labelLarge?.copyWith(fontSize: 14),
    );

    return ThemeData(
      useMaterial3: true,
      textTheme: textTheme,
      colorScheme: scheme,
      fontFamily: VizoTypography.fontFamily,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: textTheme.titleLarge?.copyWith(color: scheme.onSurface),
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: textTheme.bodyLarge?.copyWith(color: scheme.onSurface),
        subtitleTextStyle:
            textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        iconColor: scheme.onSurface,
        minVerticalPadding: 10,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VizoRadii.lg),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: rounded,
          textStyle: const TextStyle(
            fontFamily: VizoTypography.fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: rounded,
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: scheme.secondaryContainer,
          selectedForegroundColor: scheme.onSecondaryContainer,
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: VizoSpacing.md + 2,
          vertical: VizoSpacing.sm,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(VizoRadii.pill),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(VizoRadii.pill),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        indicatorColor: scheme.secondaryContainer,
        surfaceTintColor: Colors.transparent,
      ),
      tabBarTheme: TabBarThemeData(
        indicatorColor: VizoColors.orange,
        indicatorSize: TabBarIndicatorSize.label,
        labelColor: scheme.onSurface,
        unselectedLabelColor: scheme.onSurfaceVariant,
        dividerColor: scheme.outlineVariant,
        labelStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outlineVariant),
        backgroundColor: scheme.surfaceContainerLowest,
        selectedColor: VizoColors.orange,
        checkmarkColor: VizoColors.text,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VizoRadii.md),
        ),
      ),
    );
  }
}
