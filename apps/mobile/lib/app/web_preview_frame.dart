import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:vizo_ui/vizo_ui.dart';

/// In the web preview on a wide screen (laptop / desktop), shows the app at
/// phone size in the middle of the window so it looks like it will on an
/// iPhone. On a phone-sized screen the app fills the window as normal.
class WebPreviewFrame extends StatelessWidget {
  const WebPreviewFrame({required this.child, super.key});

  final Widget child;

  static const double _phoneWidth = 430;
  static const double _phoneHeight = 932;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width <= 600) return child;

    final height = math.min(media.size.height - VizoSpacing.lg * 2, _phoneHeight);
    final phoneSize = Size(_phoneWidth, height);

    return ColoredBox(
      color: VizoColors.charcoal,
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(40),
            boxShadow: const [
              BoxShadow(blurRadius: 40, color: Color(0x66000000)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(40),
            child: SizedBox.fromSize(
              size: phoneSize,
              child: MediaQuery(
                data: media.copyWith(size: phoneSize),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
