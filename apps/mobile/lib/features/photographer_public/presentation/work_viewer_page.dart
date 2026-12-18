import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../l10n/app_localizations.dart';
import '../../photographer/presentation/formatting.dart';
import '../../portfolio/application/portfolio_providers.dart';
import '../../portfolio/presentation/work_thumb.dart';
import 'photographer_chrome.dart';
import 'work_filter.dart';

const _night = VizoColors.nightBackground;
const _nightButton = VizoColors.charcoal;

/// One photo or clip, full screen and uncropped; swipe for the next.
class WorkViewerPage extends ConsumerWidget {
  const WorkViewerPage({
    required this.photographerId,
    required this.itemId,
    this.filter = WorkFilter.all,
    super.key,
  });

  final String photographerId;
  final String itemId;
  final WorkFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) => whenPhotographerLoaded(
        context,
        ref.watch(publicPhotographerProvider(photographerId)),
        (data) {
          final items = filter.apply(data.portfolio);
          if (items.isEmpty) {
            return PhotographerFallback.message(
              icon: Icons.photo_library_outlined,
              title: AppLocalizations.of(context).noWorkYet,
            );
          }
          return _Viewer(
            data: data,
            items: items,
            start: math.max(0, items.indexWhere((i) => i.id == itemId)),
          );
        },
      );
}

class _Viewer extends ConsumerStatefulWidget {
  const _Viewer({required this.data, required this.items, required this.start});

  final PublicPhotographer data;
  final List<PortfolioItem> items;
  final int start;

  @override
  ConsumerState<_Viewer> createState() => _ViewerState();
}

class _ViewerState extends ConsumerState<_Viewer> {
  static const _stripItem = 68.0;

  late final _pages = PageController(initialPage: widget.start);
  late final _strip = ScrollController(
    initialScrollOffset: math.max(0, (widget.start - 2) * _stripItem),
  );
  late int _index = widget.start;

  @override
  void dispose() {
    _pages.dispose();
    _strip.dispose();
    super.dispose();
  }

  void _changed(int index) {
    setState(() => _index = index);
    if (!_strip.hasClients) return;
    _strip.animateTo(
      ((index - 2) * _stripItem).clamp(0.0, _strip.position.maxScrollExtent),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  /// The package that matches this photo's category, if any.
  PhotoPackage? _packageFor(PortfolioItem item) => item.categoryId == null
      ? null
      : widget.data.packages
          .where((p) => p.categoryId == item.categoryId)
          .firstOrNull;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final repo = ref.watch(portfolioRepositoryProvider);
    final data = widget.data;
    final id = data.profile.id;
    final items = widget.items;
    final index = math.min(_index, items.length - 1);
    final item = items[index];
    final package = _packageFor(item);
    final from = lowestPrice(data.packages);
    final caption = (item.caption ?? '').trim();
    final title = caption.isNotEmpty
        ? caption
        : package?.title ?? data.profile.displayName;
    final price = package != null
        ? formatAed(l10n, package.priceFils)
        : from != null
            ? l10n.bookStartsFrom(formatAed(l10n, from))
            : null;

    return Scaffold(
      backgroundColor: _night,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: VizoSpacing.md,
                vertical: 10,
              ),
              child: Row(
                children: [
                  RoundButton(
                    icon: Icons.close_rounded,
                    label:
                        MaterialLocalizations.of(context).closeButtonTooltip,
                    background: _nightButton,
                    foreground: VizoColors.nightText,
                    onTap: () =>
                        goBack(context, AppRoutes.photographerWork(id)),
                  ),
                  Expanded(
                    child: Text(
                      '${index + 1} / ${items.length}',
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: VizoColors.nightText,
                      ),
                    ),
                  ),
                  FavoriteButton(
                    photographerId: id,
                    background: _nightButton,
                    foreground: VizoColors.nightText,
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                onPageChanged: _changed,
                itemCount: items.length,
                itemBuilder: (context, i) => items[i].isVideo
                    ? ClipPlayer(
                        key: ValueKey(items[i].id),
                        url: repo.videoUrlFor(items[i]),
                        active: i == index,
                      )
                    : Image(
                        image: repo.imageFor(items[i]),
                        fit: BoxFit.contain,
                        semanticLabel: l10n.workPhoto(i + 1),
                        errorBuilder: (_, _, _) => const Center(
                          child: Icon(
                            Icons.broken_image_outlined,
                            size: 48,
                            color: VizoColors.nightTextMuted,
                          ),
                        ),
                      ),
              ),
            ),
            if (items.length > 1)
              SizedBox(
                height: 88,
                child: ListView.builder(
                  controller: _strip,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: VizoSpacing.md,
                  ),
                  itemExtent: _stripItem,
                  itemCount: items.length,
                  itemBuilder: (context, i) => Center(
                    child: Semantics(
                      selected: i == index,
                      child: Container(
                        width: 60,
                        height: 60,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: i == index ? VizoColors.orange : _night,
                            width: 2.5,
                          ),
                        ),
                        child: ClipOval(
                          child: WorkThumb(
                            item: items[i],
                            badge: ClipBadge.icon,
                            semanticLabel: items[i].isVideo
                                ? l10n.workClip(i + 1)
                                : l10n.workPhoto(i + 1),
                            onTap: () => _pages.animateToPage(
                              i,
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOut,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                VizoSpacing.md,
                VizoSpacing.xs,
                VizoSpacing.md,
                VizoSpacing.md,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: VizoColors.nightText,
                          ),
                        ),
                        if (price != null)
                          Text(
                            price,
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: VizoColors.nightTextMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const VizoGap(VizoSpacing.sm),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: VizoColors.orange,
                      foregroundColor: VizoColors.text,
                      minimumSize: const Size(0, 52),
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () => startBooking(context),
                    child: Text(l10n.bookLikeThis),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Plays one clip: tap to play or pause, drag the line to move through it.
class ClipPlayer extends StatefulWidget {
  const ClipPlayer({required this.url, required this.active, super.key});

  final Uri url;

  /// False once the viewer moves to another item; the clip then pauses.
  final bool active;

  @override
  State<ClipPlayer> createState() => _ClipPlayerState();
}

class _ClipPlayerState extends State<ClipPlayer> {
  late final VideoPlayerController _controller =
      VideoPlayerController.networkUrl(widget.url);
  bool _ready = false;
  bool _failed = false;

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
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void didUpdateWidget(ClipPlayer old) {
    super.didUpdateWidget(old);
    if (_ready && !widget.active && _controller.value.isPlaying) {
      _controller.pause();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    final value = _controller.value;
    if (value.isPlaying) {
      await _controller.pause();
      return;
    }
    if (value.position >= value.duration) {
      await _controller.seekTo(Duration.zero);
    }
    await _controller.play();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_failed) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.videocam_off_outlined,
              size: 44,
              color: VizoColors.nightTextMuted,
            ),
            const VizoGap(VizoSpacing.xs),
            Text(
              l10n.clipUnavailable,
              style: const TextStyle(color: VizoColors.nightTextMuted),
            ),
          ],
        ),
      );
    }
    if (!_ready) {
      return const Center(
        child: CircularProgressIndicator(color: VizoColors.orange),
      );
    }

    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: _controller,
      child: Center(
        child: AspectRatio(
          aspectRatio: _controller.value.aspectRatio,
          child: VideoPlayer(_controller),
        ),
      ),
      builder: (context, value, video) => Stack(
        fit: StackFit.expand,
        children: [
          video!,
          aboveVideo(
            child: Semantics(
              button: true,
              label: value.isPlaying ? l10n.pauseClip : l10n.playClip,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _toggle,
                child: Center(
                  child: value.isPlaying
                      ? const SizedBox.shrink()
                      : const PlayBadge(
                          size: 76,
                          background: VizoColors.orange,
                          foreground: VizoColors.text,
                        ),
                ),
              ),
            ),
          ),
          Positioned(
            left: VizoSpacing.md,
            right: VizoSpacing.md,
            bottom: VizoSpacing.sm,
            child: aboveVideo(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: VizoColors.charcoal.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      _time(value.position),
                      const VizoGap(10),
                      Expanded(
                        child: VideoProgressIndicator(
                          _controller,
                          allowScrubbing: true,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          colors: const VideoProgressColors(
                            playedColor: VizoColors.orange,
                            bufferedColor: Color(0x66FFFFFF),
                            backgroundColor: Color(0x33FFFFFF),
                          ),
                        ),
                      ),
                      const VizoGap(10),
                      _time(value.duration),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _time(Duration d) => Text(
        clipLength(d.inSeconds),
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      );
}
