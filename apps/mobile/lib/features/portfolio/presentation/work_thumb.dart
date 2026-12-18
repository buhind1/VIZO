import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:video_player/video_player.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../application/portfolio_providers.dart';

/// "0:24" for 24 seconds.
String clipLength(int? seconds) {
  final s = seconds ?? 0;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// On the web a video is drawn by the browser and swallows taps and swipes;
/// this hands them back to the Flutter widgets above it.
Widget aboveVideo({required Widget child}) =>
    kIsWeb ? PointerInterceptor(child: child) : child;

/// How a clip is marked on its thumbnail.
enum ClipBadge { length, icon, none }

/// A photo, or the first frame of a clip, filling its parent and tappable.
class WorkThumb extends ConsumerWidget {
  const WorkThumb({
    required this.item,
    this.onTap,
    this.semanticLabel,
    this.badge = ClipBadge.length,
    super.key,
  });

  final PortfolioItem item;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final ClipBadge badge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(portfolioRepositoryProvider);
    final tap = Material(
      type: MaterialType.transparency,
      // Filled explicitly: the web interceptor gives loose constraints.
      child: InkWell(onTap: onTap, child: const SizedBox.expand()),
    );

    return Semantics(
      button: onTap != null,
      image: true,
      label: semanticLabel,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (item.isVideo)
            ClipFrame(
              key: ValueKey(item.id),
              url: repo.videoUrlFor(item),
            )
          else
            Image(
              image: repo.imageFor(item),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const ColoredBox(
                color: VizoColors.peach,
                child: Icon(
                  Icons.broken_image_outlined,
                  color: VizoColors.charcoal,
                ),
              ),
            ),
          if (item.isVideo && badge == ClipBadge.length)
            PositionedDirectional(
              end: 6,
              bottom: 6,
              child: _LengthBadge(seconds: item.durationSeconds),
            ),
          if (item.isVideo && badge == ClipBadge.icon)
            const Center(child: PlayBadge(size: 26)),
          if (onTap != null) item.isVideo ? aboveVideo(child: tap) : tap,
        ],
      ),
    );
  }
}

/// A round play mark.
class PlayBadge extends StatelessWidget {
  const PlayBadge({
    required this.size,
    this.background = VizoColors.charcoal,
    this.foreground = Colors.white,
    super.key,
  });

  final double size;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: Icon(
        Icons.play_arrow_rounded,
        size: size * 0.62,
        color: foreground,
      ),
    );
  }
}

class _LengthBadge extends StatelessWidget {
  const _LengthBadge({required this.seconds});

  final int? seconds;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        padding: const EdgeInsets.fromLTRB(5, 2, 8, 2),
        decoration: BoxDecoration(
          color: VizoColors.charcoal,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.play_arrow_rounded,
              size: 15,
              color: VizoColors.orange,
            ),
            Text(
              clipLength(seconds),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The opening frame of a clip; a dark tile until it loads, or if it can't.
class ClipFrame extends StatefulWidget {
  const ClipFrame({required this.url, super.key});

  final Uri url;

  @override
  State<ClipFrame> createState() => _ClipFrameState();
}

class _ClipFrameState extends State<ClipFrame> {
  // "#t" makes Safari on iPhone draw the first frame before playing.
  late final VideoPlayerController _controller = VideoPlayerController.networkUrl(
    kIsWeb ? widget.url.replace(fragment: 't=0.1') : widget.url,
  );
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await _controller.initialize();
      if (mounted) setState(() => _ready = true);
    } catch (_) {
      // The dark tile stays.
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = _controller.value.size;
    if (!_ready || size.isEmpty) {
      return const ColoredBox(color: Color(0xFF3A3A40));
    }
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
        width: size.width,
        height: size.height,
        child: VideoPlayer(_controller),
      ),
    );
  }
}
