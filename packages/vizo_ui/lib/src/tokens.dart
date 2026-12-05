import 'package:material_ui/material_ui.dart';

/// VIZO brand colours — "warm" direction, palette C9 (charcoal & orange).
abstract final class VizoColors {
  /// Main brand colour: headers, primary buttons, the hero card.
  static const Color charcoal = Color(0xFF2B2B2E);

  /// Accent: the sun in the logo, selected chips, highlights.
  /// Use with [text] on top, never white (contrast).
  static const Color orange = Color(0xFFFF8A3D);

  /// Soft orange for selected states and light highlights.
  static const Color peach = Color(0xFFFFE1CC);

  /// Warm off-white page background.
  static const Color cream = Color(0xFFFAF7F2);

  static const Color surface = Color(0xFFFFFFFF);
  static const Color text = Color(0xFF1E1E20);
  static const Color textMuted = Color(0xFF55555B);
  static const Color border = Color(0xFFE6E0D6);

  // Dark theme
  static const Color nightBackground = Color(0xFF161618);
  static const Color nightSurface = Color(0xFF222225);
  static const Color nightText = Color(0xFFF3EFE8);
  static const Color nightTextMuted = Color(0xFFB4B0A8);
  static const Color nightBorder = Color(0xFF34343A);

  // Status
  static const Color success = Color(0xFF2E7D5B);
  static const Color warning = Color(0xFFB7791F);
  static const Color danger = Color(0xFFB3261E);
}

/// Typefaces, bundled in this package (SIL Open Font License).
abstract final class VizoTypography {
  /// All app text: Noto Sans Arabic (covers Arabic and Latin).
  static const String fontFamily = 'packages/vizo_ui/NotoSansArabic';

  /// The VIZO wordmark only.
  static const String brandFontFamily = 'packages/vizo_ui/Alexandria';
}

/// 4-pt spacing scale.
abstract final class VizoSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
}

/// The warm direction uses generous, friendly rounding everywhere.
abstract final class VizoRadii {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 22;
  static const double pill = 999;
}
