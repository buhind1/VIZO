import 'package:material_ui/material_ui.dart';

/// Icon for a photography category, from the `icon` column of
/// `public.categories`. Weddings use a hand-drawn ring, which the Material
/// icon set does not include.
class CategoryIcon extends StatelessWidget {
  const CategoryIcon(this.name, {this.size = 24, this.color, super.key});

  final String? name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? IconTheme.of(context).color ?? Colors.black;
    if (name == 'ring' || name == 'favorite') {
      return WeddingRingIcon(size: size, color: resolvedColor);
    }
    return Icon(_iconData(name), size: size, color: resolvedColor);
  }

  static IconData _iconData(String? name) => switch (name) {
        'child_care' => Icons.child_care,
        'inventory_2' => Icons.inventory_2_outlined,
        'restaurant' => Icons.restaurant,
        'checkroom' => Icons.checkroom,
        'portrait' => Icons.portrait,
        'celebration' => Icons.celebration_outlined,
        _ => Icons.photo_camera_outlined,
      };
}

/// A ring with a gem on top, drawn to match the outlined Material icons.
class WeddingRingIcon extends StatelessWidget {
  const WeddingRingIcon({required this.size, required this.color, super.key});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _RingPainter(color)),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final band = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.085;
    canvas.drawCircle(Offset(s * 0.5, s * 0.62), s * 0.29, band);

    final gem = Path()
      ..moveTo(s * 0.5, s * 0.36)
      ..lineTo(s * 0.33, s * 0.2)
      ..lineTo(s * 0.4, s * 0.1)
      ..lineTo(s * 0.6, s * 0.1)
      ..lineTo(s * 0.67, s * 0.2)
      ..close();
    canvas.drawPath(gem, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.color != color;
}
