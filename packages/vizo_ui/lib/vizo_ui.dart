/// VIZO design system.
///
/// Layout rule for RTL: always use the *directional* variants
/// (`EdgeInsetsDirectional`, `AlignmentDirectional`,
/// `BorderRadiusDirectional`, `start`/`end`) instead of `left`/`right`, so
/// every screen mirrors correctly between Arabic and English.
library;

export 'src/theme.dart';
export 'src/tokens.dart';
export 'src/widgets/vizo_empty_state.dart';
export 'src/widgets/vizo_gap.dart';
export 'src/widgets/vizo_logo.dart';
