import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../availability/presentation/public_availability.dart';
import '../../catalog/data/categories_repository.dart';
import '../../catalog/data/emirates_repository.dart';
import '../../catalog/presentation/category_icon.dart';
import '../../photographer/presentation/formatting.dart';
import '../../portfolio/application/portfolio_providers.dart';

/// A photographer's page as clients see it.
class PublicPhotographerPage extends ConsumerWidget {
  const PublicPhotographerPage({required this.photographerId, super.key});

  final String photographerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(publicPhotographerProvider(photographerId));

    return data.when(
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: VizoEmptyState(
          icon: Icons.cloud_off_outlined,
          title: l10n.errorGeneric,
        ),
      ),
      data: (p) => p == null
          ? Scaffold(
              appBar: AppBar(),
              body: VizoEmptyState(
                icon: Icons.person_off_outlined,
                title: l10n.photographerNotFound,
              ),
            )
          : _PublicBody(data: p),
    );
  }
}

class _PublicBody extends ConsumerWidget {
  const _PublicBody({required this.data});

  final PublicPhotographer data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final profile = data.profile;
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final emirates = {
      for (final e in ref.watch(emiratesProvider).value ?? const <Emirate>[])
        e.code: e,
    };
    final repo = ref.watch(portfolioRepositoryProvider);

    final specialty = categories
        .where((c) => c.id == profile.specialtyCategoryId)
        .firstOrNull;

    String emirateName(String? code) =>
        code == null ? '' : emirates[code]?.name.resolve(lang) ?? code;

    final subtitle = [
      if (profile.baseEmirate != null) emirateName(profile.baseEmirate),
      if (profile.yearsExperience != null)
        l10n.yearsExperience(profile.yearsExperience!),
    ].join(' · ');

    void comingSoon() => ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.comingSoon)));

    return Scaffold(
      appBar: AppBar(title: Text(profile.displayName)),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsetsDirectional.all(VizoSpacing.md + 4),
            sliver: SliverList.list(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: VizoColors.charcoal,
                      child: Text(
                        profile.displayName.characters.first,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: VizoColors.orange,
                        ),
                      ),
                    ),
                    const VizoGap(VizoSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.displayName,
                            style: theme.textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          if (subtitle.isNotEmpty)
                            Text(
                              subtitle,
                              style: TextStyle(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          const VizoGap(VizoSpacing.xs),
                          Wrap(
                            spacing: VizoSpacing.xs,
                            runSpacing: VizoSpacing.xxs,
                            children: [
                              _Badge(
                                icon: Icons.star_rounded,
                                text: profile.ratingCount == 0
                                    ? l10n.newPhotographer
                                    : '${profile.ratingAvg.toStringAsFixed(1)} (${profile.ratingCount})',
                              ),
                              _Badge(
                                icon: profile.bookingMode == BookingMode.instant
                                    ? Icons.bolt_rounded
                                    : Icons.how_to_reg_outlined,
                                text: bookingModeLabel(l10n, profile.bookingMode),
                              ),
                              if (specialty != null)
                                _Badge(
                                  icon: Icons.workspace_premium_outlined,
                                  text: l10n.specialtyBadge(
                                    specialty.name.resolve(lang),
                                  ),
                                ),
                              if (!profile.worksAlone)
                                _Badge(
                                  icon: Icons.groups_outlined,
                                  text: l10n.teamBadge(profile.teamSize),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if ((profile.bio ?? '').trim().isNotEmpty) ...[
                  _Heading(l10n.publicAbout),
                  Text(profile.bio!, style: const TextStyle(height: 1.6)),
                ],
                if (data.categoryIds.isNotEmpty) ...[
                  _Heading(l10n.sectionCategories),
                  Wrap(
                    spacing: VizoSpacing.xs,
                    runSpacing: VizoSpacing.xs,
                    children: [
                      for (final c in categories)
                        if (data.categoryIds.contains(c.id))
                          Chip(
                            avatar: CategoryIcon(c.icon, size: 18),
                            label: Text(c.name.resolve(lang)),
                          ),
                    ],
                  ),
                ],
                if (data.serviceAreas.isNotEmpty) ...[
                  _Heading(l10n.publicServes),
                  Wrap(
                    spacing: VizoSpacing.xs,
                    runSpacing: VizoSpacing.xs,
                    children: [
                      for (final a in data.serviceAreas)
                        Chip(
                          label: Text(
                            a.travelFeeFils == 0
                                ? emirateName(a.emirateCode)
                                : '${emirateName(a.emirateCode)} · ${l10n.travelFeeShort(formatFilsAsAed(a.travelFeeFils))}',
                          ),
                        ),
                    ],
                  ),
                ],
                if (data.packages.isNotEmpty) ...[
                  _Heading(l10n.publicPackages),
                  for (final p in data.packages)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        bottom: VizoSpacing.sm,
                      ),
                      child: _PackageCard(package: p, onBook: comingSoon),
                    ),
                ],
                _Heading(l10n.publicAvailability),
                PublicAvailability(profile: profile),
                if (data.portfolio.isNotEmpty) _Heading(l10n.publicWork),
              ],
            ),
          ),
          if (data.portfolio.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                VizoSpacing.md + 4,
                0,
                VizoSpacing.md + 4,
                VizoSpacing.xl,
              ),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                ),
                itemCount: data.portfolio.length,
                itemBuilder: (context, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(VizoRadii.sm),
                  child: Image(
                    image: repo.imageFor(data.portfolio[i]),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const ColoredBox(
                      color: VizoColors.peach,
                      child: Icon(Icons.broken_image_outlined),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        top: VizoSpacing.lg,
        bottom: VizoSpacing.sm,
      ),
      child: Text(
        text,
        style: Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(VizoRadii.pill),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: VizoSpacing.xs + 2,
          vertical: 3,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: VizoColors.text),
            const VizoGap(4),
            Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: VizoColors.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PackageCard extends StatelessWidget {
  const _PackageCard({required this.package, required this.onBook});

  final PhotoPackage package;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final details = [
      formatMinutes(l10n, package.durationMinutes),
      if (package.photosCount != null) l10n.photosCount(package.photosCount!),
      if (package.deliveryDays != null)
        l10n.deliveryIn(l10n.daysCount(package.deliveryDays!)),
    ].join(' · ');

    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(VizoSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    package.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  formatAed(l10n, package.priceFils),
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const VizoGap(VizoSpacing.xxs),
            Text(
              details,
              style: TextStyle(
                fontSize: 13,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if ((package.description ?? '').isNotEmpty) ...[
              const VizoGap(VizoSpacing.xs),
              Text(package.description!),
            ],
            const VizoGap(VizoSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(120, 44),
                ),
                onPressed: onBook,
                child: Text(l10n.bookCta),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
