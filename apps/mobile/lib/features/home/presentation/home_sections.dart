import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../l10n/app_localizations.dart';
import '../../catalog/presentation/category_icon.dart';
import '../data/home_samples.dart';

const _sidePadding = VizoSpacing.md + 4;

void _comingSoon(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(AppLocalizations.of(context).comingSoon)),
  );
}

String _lang(BuildContext context) =>
    Localizations.localeOf(context).languageCode;

/// Section title with an optional "see all" link.
class SectionHeader extends StatelessWidget {
  const SectionHeader({required this.title, this.onSeeAll, super.key});

  final String title;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        _sidePadding,
        VizoSpacing.lg,
        VizoSpacing.xs,
        VizoSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (onSeeAll != null)
            TextButton(
              onPressed: onSeeAll,
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.onSurfaceVariant,
              ),
              child: Text(AppLocalizations.of(context).seeAll),
            ),
        ],
      ),
    );
  }
}

/// Compact horizontal row of categories: small round icons with a label.
class CategoryStrip extends StatelessWidget {
  const CategoryStrip({required this.categories, super.key});

  final List<PhotoCategory> categories;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final languageCode = _lang(context);

    return SizedBox(
      height: 92,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: _sidePadding,
        ),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const VizoGap(VizoSpacing.xs),
        itemBuilder: (context, i) {
          final category = categories[i];
          return SizedBox(
            width: 72,
            child: InkWell(
              borderRadius: BorderRadius.circular(VizoRadii.md),
              onTap: () =>
                  context.go('${AppRoutes.explore}?category=${category.id}'),
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLowest,
                      shape: BoxShape.circle,
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: CategoryIcon(
                      category.icon,
                      size: 26,
                      color: scheme.onSurface,
                    ),
                  ),
                  const VizoGap(VizoSpacing.xs),
                  Text(
                    category.name.resolve(languageCode),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Swipeable promotional cards.
class OffersCarousel extends StatelessWidget {
  const OffersCarousel({super.key});

  static const _backgrounds = [
    VizoColors.orange,
    VizoColors.charcoal,
    VizoColors.peach,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final languageCode = _lang(context);

    return SizedBox(
      height: 156,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: _sidePadding,
        ),
        itemCount: sampleOffers.length,
        separatorBuilder: (_, _) => const VizoGap(VizoSpacing.sm),
        itemBuilder: (context, i) {
          final offer = sampleOffers[i];
          final background = _backgrounds[offer.style % _backgrounds.length];
          final onDark = background == VizoColors.charcoal;
          final foreground = onDark ? Colors.white : VizoColors.text;

          return SizedBox(
            width: 290,
            child: Material(
              color: background,
              borderRadius: BorderRadius.circular(VizoRadii.lg),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _comingSoon(context),
                child: Stack(
                  children: [
                    PositionedDirectional(
                      end: -10,
                      bottom: -14,
                      child: ExcludeSemantics(
                        child: Opacity(
                          opacity: onDark ? 0.9 : 0.22,
                          child: CategoryIcon(
                            offer.categoryIcon,
                            size: 110,
                            color: onDark ? VizoColors.orange : VizoColors.text,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        VizoSpacing.md + 2,
                        VizoSpacing.md + 2,
                        96,
                        VizoSpacing.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            offer.title.resolve(languageCode),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17,
                              height: 1.3,
                              fontWeight: FontWeight.w700,
                              color: foreground,
                            ),
                          ),
                          const VizoGap(VizoSpacing.xxs),
                          Text(
                            offer.subtitle.resolve(languageCode),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: foreground.withValues(alpha: 0.85),
                            ),
                          ),
                          const Spacer(),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: onDark ? VizoColors.orange : VizoColors.charcoal,
                              borderRadius:
                                  BorderRadius.circular(VizoRadii.pill),
                            ),
                            child: Padding(
                              padding: const EdgeInsetsDirectional.symmetric(
                                horizontal: VizoSpacing.sm,
                                vertical: 6,
                              ),
                              child: Text(
                                l10n.offerCta,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      onDark ? VizoColors.text : Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Rating extends StatelessWidget {
  const _Rating({required this.rating, required this.reviews});

  final double rating;
  final int reviews;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, size: 16, color: VizoColors.orange),
        const VizoGap(2),
        Text(
          rating.toStringAsFixed(1),
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const VizoGap(2),
        Text('($reviews)', style: TextStyle(fontSize: 12, color: muted)),
      ],
    );
  }
}

/// Horizontal row of featured photographer cards.
class FeaturedPhotographersRow extends StatelessWidget {
  const FeaturedPhotographersRow({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final languageCode = _lang(context);

    return SizedBox(
      height: 226,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: _sidePadding,
        ),
        itemCount: samplePhotographers.length,
        separatorBuilder: (_, _) => const VizoGap(VizoSpacing.sm),
        itemBuilder: (context, i) {
          final p = samplePhotographers[i];
          final dark = i.isOdd;
          return SizedBox(
            width: 196,
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _comingSoon(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 128,
                      width: double.infinity,
                      child: ColoredBox(
                        color: dark ? VizoColors.charcoal : VizoColors.peach,
                        child: Stack(
                          children: [
                            Center(
                              child: CategoryIcon(
                                p.categoryIcon,
                                size: 40,
                                color: dark
                                    ? VizoColors.orange
                                    : VizoColors.charcoal,
                              ),
                            ),
                            if (p.instantBooking)
                              PositionedDirectional(
                                top: VizoSpacing.xs,
                                start: VizoSpacing.xs,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: VizoColors.surface,
                                    borderRadius:
                                        BorderRadius.circular(VizoRadii.pill),
                                  ),
                                  child: Padding(
                                    padding:
                                        const EdgeInsetsDirectional.symmetric(
                                      horizontal: VizoSpacing.xs,
                                      vertical: 3,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.bolt_rounded,
                                          size: 14,
                                          color: VizoColors.orange,
                                        ),
                                        Text(
                                          l10n.instantBooking,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: VizoColors.text,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.all(VizoSpacing.sm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name.resolve(languageCode),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const VizoGap(2),
                          Text(
                            '${p.specialty.resolve(languageCode)} · '
                            '${p.emirate.resolve(languageCode)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const VizoGap(VizoSpacing.xxs),
                          _Rating(rating: p.rating, reviews: p.reviews),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Three steps explaining how booking works.
class HowItWorks extends StatelessWidget {
  const HowItWorks({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final steps = [
      (l10n.step1Title, l10n.step1Body),
      (l10n.step2Title, l10n.step2Body),
      (l10n.step3Title, l10n.step3Body),
    ];

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: _sidePadding),
      child: Card(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(VizoSpacing.md),
          child: Column(
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                if (i > 0) const VizoGap(VizoSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: VizoColors.orange,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: VizoColors.text,
                        ),
                      ),
                    ),
                    const VizoGap(VizoSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            steps[i].$1,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const VizoGap(2),
                          Text(
                            steps[i].$2,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Vertical list of the best-rated photographers.
class TopRatedList extends StatelessWidget {
  const TopRatedList({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final languageCode = _lang(context);
    final top = [...samplePhotographers]
      ..sort((a, b) => b.rating.compareTo(a.rating));

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: _sidePadding),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < 3 && i < top.length; i++) ...[
              if (i > 0) Divider(height: 1, color: scheme.outlineVariant),
              ListTile(
                onTap: () => _comingSoon(context),
                leading: CircleAvatar(
                  backgroundColor: VizoColors.peach,
                  child: CategoryIcon(
                    top[i].categoryIcon,
                    size: 20,
                    color: VizoColors.charcoal,
                  ),
                ),
                title: Text(
                  top[i].name.resolve(languageCode),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  '${top[i].specialty.resolve(languageCode)} · '
                  '${top[i].emirate.resolve(languageCode)}',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: _Rating(
                  rating: top[i].rating,
                  reviews: top[i].reviews,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
