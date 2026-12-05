import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../core/layout.dart';
import '../../../l10n/app_localizations.dart';
import '../../account/presentation/account_page.dart' show publicProfileLink;
import '../../availability/presentation/availability_calendar.dart';
import '../../availability/presentation/public_availability.dart';
import '../../catalog/data/categories_repository.dart';
import '../../catalog/data/emirates_repository.dart';
import '../../photographer/presentation/formatting.dart';
import '../../portfolio/application/portfolio_providers.dart';

/// A photographer's page as clients see it (design M3, without highlights):
/// avatar and numbers, a short identity block, two actions, then tabs for
/// work, packages and availability.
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

enum _Tab { work, packages, availability }

class _PublicBody extends ConsumerStatefulWidget {
  const _PublicBody({required this.data});

  final PublicPhotographer data;

  @override
  ConsumerState<_PublicBody> createState() => _PublicBodyState();
}

class _PublicBodyState extends ConsumerState<_PublicBody> {
  _Tab _tab = _Tab.work;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final lang = Localizations.localeOf(context).languageCode;
    final data = widget.data;
    final profile = data.profile;
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final emirates = {
      for (final e in ref.watch(emiratesProvider).value ?? const <Emirate>[])
        e.code: e,
    };

    String emirateName(String code) =>
        emirates[code]?.name.resolve(lang) ?? code;

    final specialty = categories
        .where((c) => c.id == profile.specialtyCategoryId)
        .firstOrNull;
    final identity = [
      if (specialty != null) l10n.specialtyBadge(specialty.name.resolve(lang)),
      if (!profile.worksAlone) l10n.teamBadge(profile.teamSize),
    ].join(' · ');

    final areas = [
      for (final a in data.serviceAreas)
        a.travelFeeFils == 0
            ? emirateName(a.emirateCode)
            : '${emirateName(a.emirateCode)} (${l10n.travelFeeShort(formatFilsAsAed(a.travelFeeFils))})',
    ].join('، ');
    final shoots = [
      for (final c in categories)
        if (data.categoryIds.contains(c.id)) c.name.resolve(lang),
    ].join('، ');

    final facts = <(IconData, String)>[
      if (areas.isNotEmpty) (Icons.place_outlined, l10n.coversAreas(areas)),
      if (shoots.isNotEmpty)
        (Icons.photo_camera_outlined, l10n.shootsCategories(shoots)),
      if (profile.yearsExperience != null)
        (
          Icons.workspace_premium_outlined,
          l10n.yearsExperience(profile.yearsExperience!),
        ),
      profile.bookingMode == BookingMode.instant
          ? (Icons.bolt_rounded, l10n.instantConfirmPublic)
          : (
              Icons.how_to_reg_outlined,
              l10n.confirmWithin(l10n.hoursCount(profile.responseWindowHours)),
            ),
    ];

    final rating = profile.ratingCount == 0
        ? l10n.newPhotographer
        : profile.ratingAvg.toStringAsFixed(1);

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: l10n.quickShare,
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await Clipboard.setData(
                ClipboardData(text: publicProfileLink(profile.id)),
              );
              messenger.showSnackBar(
                SnackBar(content: Text(l10n.linkCopiedGeneric)),
              );
            },
          ),
          const VizoGap(VizoSpacing.xs),
        ],
      ),
      body: ListView(
        padding: EdgeInsetsDirectional.only(bottom: bottomClearance(context)),
        children: [
          // Avatar and numbers.
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: VizoSpacing.lg,
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: VizoColors.charcoal,
                  child: Text(
                    profile.displayName.characters.first,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: VizoColors.orange,
                    ),
                  ),
                ),
                const VizoGap(VizoSpacing.md),
                Expanded(
                  child: Row(
                    children: [
                      _Stat(value: '${data.portfolio.length}', label: l10n.publicWork),
                      _Stat(value: '${data.packages.length}', label: l10n.publicPackages),
                      _Stat(value: rating, label: l10n.ratingLabel),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const VizoGap(VizoSpacing.md),
          // Identity.
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: VizoSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.displayName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (identity.isNotEmpty)
                  Text(
                    identity,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: ToneColors.orange,
                    ),
                  ),
                if ((profile.bio ?? '').trim().isNotEmpty) ...[
                  const VizoGap(VizoSpacing.xxs),
                  Text(
                    profile.bio!.trim(),
                    style: const TextStyle(fontSize: 14, height: 1.7),
                  ),
                ],
                const VizoGap(VizoSpacing.sm),
                for (final (icon, text) in facts)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, size: 17, color: muted),
                        const VizoGap(VizoSpacing.xs),
                        Expanded(
                          child: Text(
                            text,
                            style: TextStyle(fontSize: 13, color: muted),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          // Actions.
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              VizoSpacing.lg,
              VizoSpacing.sm,
              VizoSpacing.lg,
              0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: VizoColors.orange,
                      foregroundColor: VizoColors.charcoal,
                      minimumSize: const Size(0, 46),
                    ),
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.comingSoon)),
                    ),
                    child: Text(l10n.bookCta),
                  ),
                ),
                const VizoGap(VizoSpacing.xs),
                Expanded(
                  child: FilledButton.tonal(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 46),
                    ),
                    onPressed: () => setState(() => _tab = _Tab.packages),
                    child: Text(l10n.publicPackages),
                  ),
                ),
              ],
            ),
          ),
          const VizoGap(VizoSpacing.md),
          // Tabs.
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
            ),
            child: Row(
              children: [
                for (final (tab, icon, label) in [
                  (_Tab.work, Icons.grid_on_rounded, l10n.publicWork),
                  (
                    _Tab.packages,
                    Icons.local_offer_outlined,
                    l10n.publicPackages,
                  ),
                  (
                    _Tab.availability,
                    Icons.calendar_month_outlined,
                    l10n.publicAvailability,
                  ),
                ])
                  Expanded(
                    child: _TabIcon(
                      icon: icon,
                      label: label,
                      selected: _tab == tab,
                      onTap: () => setState(() => _tab = tab),
                    ),
                  ),
              ],
            ),
          ),
          switch (_tab) {
            _Tab.work => _WorkGrid(data: data),
            _Tab.packages => Padding(
                padding: const EdgeInsets.all(VizoSpacing.md),
                child: data.packages.isEmpty
                    ? _Empty(l10n.noPackagesYet)
                    : Column(
                        children: [
                          for (final p in data.packages)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                bottom: VizoSpacing.sm,
                              ),
                              child: _PackageCard(package: p),
                            ),
                        ],
                      ),
              ),
            _Tab.availability => Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  VizoSpacing.md,
                  VizoSpacing.md,
                  VizoSpacing.md,
                  0,
                ),
                child: PublicAvailability(profile: profile),
              ),
          },
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _TabIcon extends StatelessWidget {
  const _TabIcon({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: label,
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: selected ? scheme.onSurface : Colors.transparent,
                  width: 2,
                ),
              ),
            ),
            child: Icon(
              icon,
              size: 23,
              color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _WorkGrid extends ConsumerWidget {
  const _WorkGrid({required this.data});

  final PublicPhotographer data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (data.portfolio.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(VizoSpacing.md),
        child: _Empty(l10n.noWorkYet),
      );
    }
    final repo = ref.watch(portfolioRepositoryProvider);
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 2),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 2,
          crossAxisSpacing: 2,
        ),
        itemCount: data.portfolio.length,
        itemBuilder: (context, i) => Image(
          image: repo.imageFor(data.portfolio[i]),
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const ColoredBox(
            color: VizoColors.peach,
            child: Icon(Icons.broken_image_outlined),
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: VizoSpacing.xl),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }
}

class _PackageCard extends StatelessWidget {
  const _PackageCard({required this.package});

  final PhotoPackage package;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final details = <(IconData, String)>[
      (Icons.schedule_outlined, formatMinutes(l10n, package.durationMinutes)),
      if (package.photosCount != null)
        (Icons.photo_library_outlined, l10n.photosCount(package.photosCount!)),
      if (package.deliveryDays != null)
        (
          Icons.local_shipping_outlined,
          l10n.deliveryIn(l10n.daysCount(package.deliveryDays!)),
        ),
    ];

    return Container(
      padding: const EdgeInsets.all(VizoSpacing.md),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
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
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const VizoGap(VizoSpacing.xs),
          Wrap(
            spacing: VizoSpacing.md,
            runSpacing: 4,
            children: [
              for (final (icon, text) in details)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 15, color: muted),
                    const VizoGap(4),
                    Text(text, style: TextStyle(fontSize: 12.5, color: muted)),
                  ],
                ),
            ],
          ),
          if ((package.description ?? '').isNotEmpty) ...[
            const VizoGap(VizoSpacing.xs),
            Text(
              package.description!,
              style: const TextStyle(fontSize: 13.5, height: 1.6),
            ),
          ],
        ],
      ),
    );
  }
}
