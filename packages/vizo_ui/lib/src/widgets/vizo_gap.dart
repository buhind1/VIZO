import 'package:material_ui/material_ui.dart';

/// Fixed empty space inside a Row or Column.
class VizoGap extends StatelessWidget {
  const VizoGap(this.size, {super.key});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size);
}
