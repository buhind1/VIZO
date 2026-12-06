import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../l10n/app_localizations.dart';
import '../../account/presentation/account_page.dart' show publicProfileLink;
import '../../auth/application/auth_providers.dart';
import '../../catalog/data/categories_repository.dart';
import '../../discovery/application/discovery_providers.dart';
import '../../discovery/presentation/discovery_widgets.dart';
import '../../photographer/presentation/formatting.dart';

const _feedBackground = Color(0xFF141416);
const _pageSize = 12;

/// Explore (design P1): photographers' work one photo at a time, full
/// screen, swiped upwards. Shuffled fairly so everyone gets a turn.
class ExplorePage extends ConsumerStatefulWidget {
  const ExplorePage({this.initialCategoryId, super.key});

  /// Pre-selected category, e.g. when opened from a category on Home
  /// (`/explore?category=3`).
  final int? initialCategoryId;

  @override
  ConsumerState<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends ConsumerState<ExplorePage> {
  final _pages = PageController();
  final _items = <FeedItem>[];
  int? _category;
  bool _loading = false;
  bool _done = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategoryId;
    _load();
  }

  @override
  void didUpdateWidget(ExplorePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCategoryId != oldWidget.initialCategoryId) {
      _select(widget.initialCategoryId);
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loading || _done) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    final category = _category;
    try {
      final more = await ref.read(discoveryRepositoryProvider).fetchFeed(
            seed: ref.read(feedSeedProvider),
            categoryId: category,
            limit: _pageSize,
            offset: _items.length,
          );
      if (!mounted || category != _category) return;
      setState(() {
        _items.addAll(more);
        _done = more.length < _pageSize;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _select(int? category) {
    if (category == _category && _items.isNotEmpty) return;
    setState(() {
      _category = category;
      _items.clear();
      _done = false;
      _loading = false;
    });
    if (_pages.hasClients) _pages.jumpToPage(0);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final categories = ref.watch(categoriesProvider).value ?? const [];

    final Widget content;
    if (_items.isEmpty && _loading) {
      content = const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    } else if (_items.isEmpty) {
      content = _EmptyFeed(
        failed: _failed,
        onRetry: _load,
      );
    } else {
      content = PageView.builder(
        controller: _pages,
        scrollDirection: Axis.vertical,
        itemCount: _items.length,
        onPageChanged: (i) {
          if (i >= _items.length - 3) _load();
        },
        itemBuilder: (context, i) => _FeedPage(item: _items[i]),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _feedBackground,
        body: Stack(
          children: [
            Positioned.fill(child: content),
            PositionedDirectional(
              top: 0,
              start: 0,
              end: 0,
              child: SafeArea(
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  VizoSpacing.md,
                  VizoSpacing.xs,
                  VizoSpacing.md,
                  0,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 36,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _GlassChip(
                              label: l10n.feedAll,
                              selected: _category == null,
                              onTap: () => _select(null),
                            ),
                            for (final c in categories)
                              _GlassChip(
                                label: c.name.resolve(lang),
                                selected: _category == c.id,
                                onTap: () => _select(c.id),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const VizoGap(VizoSpacing.xs),
                    _GlassButton(
                      icon: Icons.search_rounded,
                      label: l10n.searchTooltip,
                      onTap: () => context.push(AppRoutes.search),
                    ),
                  ],
                ),
              ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedPage extends ConsumerWidget {
  const _FeedPage({required this.item});

  final FeedItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final signedIn = ref.watch(authStateProvider).value != null;
    final saved =
        ref.watch(favoriteIdsProvider).value?.contains(item.photographerId) ??
            false;
    final line = specialtyLine(
      ref,
      context,
      item.specialtyCategoryId,
      item.baseEmirate,
    );
    final rating = ratingText(l10n, item.ratingAvg, item.ratingCount);
    void openProfile() =>
        context.push(AppRoutes.photographer(item.photographerId));

    return Stack(
      fit: StackFit.expand,
      children: [
        Image(
          image: storageImage(ref, item.storagePath),
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF2A2A2E)),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, 0.2, 0.5, 0.9],
              colors: [
                Color(0x73000000),
                Color(0x00000000),
                Color(0x00000000),
                Color(0xC70A0A0C),
              ],
            ),
          ),
        ),
        // Actions on the side.
        PositionedDirectional(
          end: 12,
          bottom: bottom + 210,
          child: Column(
            children: [
              _RailButton(
                icon: saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: saved ? VizoColors.orange : Colors.white,
                label: l10n.feedSave,
                onTap: () => toggleFavorite(
                  context,
                  ref,
                  item.photographerId,
                  signedIn: signedIn,
                ),
              ),
              _RailButton(
                icon: Icons.ios_share_rounded,
                label: l10n.feedShare,
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await Clipboard.setData(
                    ClipboardData(text: publicProfileLink(item.photographerId)),
                  );
                  messenger.showSnackBar(
                    SnackBar(content: Text(l10n.linkCopiedGeneric)),
                  );
                },
              ),
              _RailButton(
                icon: Icons.grid_view_rounded,
                label: l10n.feedWork,
                onTap: openProfile,
              ),
            ],
          ),
        ),
        // Who took it, and booking.
        PositionedDirectional(
          start: 20,
          end: 84,
          bottom: bottom + 104,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: openProfile,
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: VizoColors.charcoal,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Text(
                        item.displayName.characters.first,
                        style: const TextStyle(
                          color: VizoColors.orange,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const VizoGap(VizoSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.displayName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Row(
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 14,
                                color: VizoColors.orange,
                              ),
                              const VizoGap(3),
                              Flexible(
                                child: Text(
                                  [rating, if (line.isNotEmpty) line].join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFFEDE6DC),
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if ((item.caption ?? '').trim().isNotEmpty) ...[
                const VizoGap(VizoSpacing.sm),
                Text(
                  item.caption!.trim(),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    height: 1.6,
                  ),
                ),
              ],
              const VizoGap(VizoSpacing.sm),
              Row(
                children: [
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: VizoColors.orange,
                      foregroundColor: VizoColors.charcoal,
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                    ),
                    onPressed: openProfile,
                    child: Text(
                      item.minPriceFils == null
                          ? l10n.bookCta
                          : l10n.bookFrom(formatAed(l10n, item.minPriceFils!)),
                    ),
                  ),
                  const VizoGap(VizoSpacing.xs),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0x80FFFFFF)),
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                    onPressed: openProfile,
                    child: Text(l10n.feedProfile),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RailButton extends StatelessWidget {
  const _RailButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = Colors.white,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: VizoSpacing.md),
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x29FFFFFF),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const VizoGap(4),
              Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlassChip extends StatelessWidget {
  const _GlassChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: selected ? Colors.white : const Color(0x29FFFFFF),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? VizoColors.text : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: label,
      onPressed: onTap,
      style: IconButton.styleFrom(
        backgroundColor: const Color(0x29FFFFFF),
        fixedSize: const Size.square(44),
      ),
      icon: Icon(icon, color: Colors.white),
    );
  }
}

class _EmptyFeed extends StatelessWidget {
  const _EmptyFeed({required this.failed, required this.onRetry});

  final bool failed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(VizoSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              failed ? Icons.cloud_off_outlined : Icons.photo_library_outlined,
              size: 44,
              color: Colors.white70,
            ),
            const VizoGap(VizoSpacing.md),
            Text(
              failed ? l10n.errorGeneric : l10n.feedEmpty,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (!failed) ...[
              const VizoGap(VizoSpacing.xs),
              Text(
                l10n.feedEmptyBody,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
            ],
            const VizoGap(VizoSpacing.md),
            if (failed)
              OutlinedButton(
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                onPressed: onRetry,
                child: Text(l10n.retry),
              )
            else
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                onPressed: () => context.push(AppRoutes.search),
                icon: const Icon(Icons.search_rounded),
                label: Text(l10n.searchTooltip),
              ),
          ],
        ),
      ),
    );
  }
}
