import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// The VIZO wordmark: "viz" followed by an "o" drawn as a sun that is also a
/// camera lens. Always laid out left-to-right, in Arabic too.
class VizoLogo extends StatelessWidget {
  const VizoLogo({this.size = 28, this.color, super.key});

  /// Height of the letters, in logical pixels.
  final double size;

  /// Colour of the letters; defaults to the theme's main text colour.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: 'VIZO',
      excludeSemantics: true,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'viz',
              style: TextStyle(
                fontFamily: VizoTypography.brandFontFamily,
                fontSize: size,
                height: 1,
                fontWeight: FontWeight.w700,
                letterSpacing: -size * 0.02,
                color: color ?? scheme.onSurface,
              ),
            ),
            SizedBox(width: size * 0.04),
            VizoSunLens(
              size: size * 0.84,
              ringColor: scheme.surface,
              centerColor: color ?? scheme.onSurface,
            ),
          ],
        ),
      ),
    );
  }
}

/// The sun-and-lens mark on its own (app icon, avatars, loaders).
class VizoSunLens extends StatelessWidget {
  const VizoSunLens({
    required this.size,
    this.ringColor = VizoColors.cream,
    this.centerColor = VizoColors.charcoal,
    super.key,
  });

  final double size;
  final Color ringColor;
  final Color centerColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _SunLensPainter(ringColor: ringColor, centerColor: centerColor),
      ),
    );
  }
}

class _SunLensPainter extends CustomPainter {
  const _SunLensPainter({required this.ringColor, required this.centerColor});

  final Color ringColor;
  final Color centerColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas
      ..drawCircle(center, r, Paint()..color = VizoColors.orange)
      ..drawCircle(center, r * 0.44, Paint()..color = ringColor)
      ..drawCircle(center, r * 0.19, Paint()..color = centerColor);
  }

  @override
  bool shouldRepaint(_SunLensPainter old) =>
      old.ringColor != ringColor || old.centerColor != centerColor;
}
