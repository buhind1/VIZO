import 'package:material_ui/material_ui.dart';

/// Brand colours. Placeholder palette until the final brand identity is
/// approved: deep ink for trust, warm gold for the premium accent.
abstract final class VizoColors {
  static const Color ink = Color(0xFF14213D);
  static const Color gold = Color(0xFFC9A227);
  static const Color sand = Color(0xFFF7F3EC);
  static const Color night = Color(0xFF0D1321);
  static const Color success = Color(0xFF2E7D5B);
  static const Color warning = Color(0xFFB7791F);
  static const Color danger = Color(0xFFB3261E);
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

abstract final class VizoRadii {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 20;
  static const double pill = 999;
}
