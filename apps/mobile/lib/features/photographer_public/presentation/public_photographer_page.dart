import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../availability/presentation/public_availability.dart';
import '../../catalog/data/categories_repository.dart';
import '../../catalog/data/emirates_repository.dart';
import '../../photographer/presentation/formatting.dart';
import '../../portfolio/application/portfolio_providers.dart';
import '../../portfolio/presentation/work_thumb.dart';
import 'lens_header.dart';
import 'photographer_chrome.dart';

/// A photographer's page as clients see it (design R6): their work through a
/// large lens, who they are, key numbers, packages, details and availability,
/// with booking always in reach at the bottom.
class PublicPhotographerPage extends ConsumerWidget {
  const PublicPhotographerPage({required this.photographerId, super.key});

  final String photographerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => whenPhotographerLoaded(
        context,
        ref.watch(publicPhotographerProvider(photographerId)),
        (data) => _PublicBody(data: data),
      );
}

class _PublicBody extends ConsumerWidget {
  const _PublicBody({required this.data});

  final PublicPhotographer data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final lang = Localizations.localeOf(context).languageCode;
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
      if (data.serviceAreas.isNotEmpty)
        data.serviceAreas.map((a) => emirateName(a.emirateCode)).join('، '),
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
    final confirm = profile.bookingMode == BookingMode.instant
        ? l10n.instantConfirmPublic
        : l10n.confirmWithin(l10n.hoursCount(profile.responseWindowHours));
    final facts = <(IconData, String)>[
      if (!profile.worksAlone)
        (Icons.groups_outlined, l10n.teamBadge(profile.teamSize)),
      if (areas.isNotEmpty) (Icons.place_outlined, l10n.coversAreas(areas)),
      if (shoots.isNotEmpty)
        (Icons.photo_camera_outlined, l10n.shootsCategories(shoots)),
      (
        profile.bookingMode == BookingMode.instant
            ? Icons.bolt_rounded
            : Icons.how_to_reg_outlined,
        confirm,
      ),
    ];
    final rating = profile.ratingCount == 0
        ? l10n.newPhotographer
        : profile.ratingAvg.toStringAsFixed(1);
    final bio = (profile.bio ?? '').trim();

    return Scaffold(
      bottomNavigationBar: _BookingBar(
        price: lowestPrice(data.packages),
        confirm: confirm,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LensHeader(data: data),
            const VizoGap(VizoSpacing.xs),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: VizoSpacing.lg),
              child: Column(
                children: [
                  Text(
                    profile.displayName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 26,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (identity.isNotEmpty)
                    Text(
                      identity,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: muted),
                    ),
                ],
              ),
            ),
            const VizoGap(VizoSpacing.md),
            _Numbers(
              entries: [
                ('${data.portfolio.length}', l10n.publicWork),
                if (profile.yearsExperience case final years?)
                  ('$years', l10n.publicYears),
                if (!profile.worksAlone)
                  ('${profile.teamSize}', l10n.publicTeam),
                (rating, l10n.ratingLabel),
              ],
            ),
            if (data.portfolio.isEmpty) _Empty(l10n.noWorkYet),
            _Section(
              title: l10n.publicPackages,
              child: data.packages.isEmpty
                  ? _Empty(l10n.noPackagesYet)
                  : Column(
                      children: [
                        for (final (i, p) in data.packages.indexed)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(
                              bottom: 10,
                            ),
                            child: _PackagePill(
                              package: p,
                              cover: _coverFor(p, i),
                            ),
                          ),
                      ],
                    ),
            ),
            _Section(
              title: l10n.publicAbout,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (bio.isNotEmpty) ...[
                    Text(
                      bio,
                      style: const TextStyle(fontSize: 14.5, height: 1.75),
                    ),
                    const VizoGap(VizoSpacing.sm),
                  ],
                  for (final (icon, text) in facts)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(icon, size: 19, color: muted),
                          const VizoGap(VizoSpacing.xs),
                          Expanded(
                            child: Text(
                              text,
                              style: TextStyle(fontSize: 13.5, color: muted),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            _Section(
              title: l10n.publicAvailability,
              child: PublicAvailability(profile: profile),
            ),
            const VizoGap(VizoSpacing.lg),
          ],
        ),
      ),
    );
  }

  /// A photo for a package: one from the same category, else the next in
  /// line; null when there are no photos.
  PortfolioItem? _coverFor(PhotoPackage package, int index) {
    final photos = data.portfolio.where((i) => !i.isVideo).toList();
    if (photos.isEmpty) return null;
    if (package.categoryId != null) {
      for (final p in photos) {
        if (p.categoryId == package.categoryId) return p;
      }
    }
    return photos[index % photos.length];
  }
}

class _BookingBar extends StatelessWidget {
  const _BookingBar({required this.price, required this.confirm});

  final int? price;
  final String confirm;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: VizoSpacing.md,
            vertical: VizoSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (price case final p?)
                      Text(
                        l10n.bookStartsFrom(formatAed(l10n, p)),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    Text(
                      confirm,
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.onSurfaceVariant,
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
                  minimumSize: const Size(148, 52),
                  textStyle: const TextStyle(
                    fontFamily: VizoTypography.fontFamily,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: () => startBooking(context),
                child: Text(l10n.bookCta),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Numbers extends StatelessWidget {
  const _Numbers({required this.entries});

  final List<(String, String)> entries;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final line = BorderSide(color: scheme.outlineVariant);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: VizoSpacing.lg),
      padding: const EdgeInsets.symmetric(vertical: VizoSpacing.sm),
      decoration: BoxDecoration(border: Border(top: line, bottom: line)),
      child: Row(
        children: [
          for (final (value, label) in entries)
            Expanded(
              child: Column(
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        VizoSpacing.lg,
        VizoSpacing.lg,
        VizoSpacing.lg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          ),
          const VizoGap(VizoSpacing.sm),
          child,
        ],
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
      padding: const EdgeInsets.symmetric(vertical: VizoSpacing.md),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }
}

/// A package as a rounded row; tapping it shows everything it includes.
class _PackagePill extends StatelessWidget {
  const _PackagePill({required this.package, required this.cover});

  final PhotoPackage package;
  final PortfolioItem? cover;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final details = [
      formatMinutes(l10n, package.durationMinutes),
      if (package.photosCount != null) l10n.photosCount(package.photosCount!),
    ].join(' · ');

    return Material(
      color: scheme.onSurface.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(40),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          isScrollControlled: true,
          builder: (context) => SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.fromSTEB(
                VizoSpacing.lg,
                0,
                VizoSpacing.lg,
                VizoSpacing.lg,
              ),
              child: _PackageDetails(package: package),
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipOval(
                child: SizedBox.square(
                  dimension: 60,
                  child: cover == null
                      ? const ColoredBox(
                          color: VizoColors.peach,
                          child: Icon(
                            Icons.photo_camera_outlined,
                            color: VizoColors.charcoal,
                          ),
                        )
                      : WorkThumb(item: cover!),
                ),
              ),
              const VizoGap(VizoSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      package.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      details,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const VizoGap(VizoSpacing.xs),
              Text(
                formatAed(l10n, package.priceFils),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const VizoGap(VizoSpacing.xs),
            ],
          ),
        ),
      ),
    );
  }
}

class _PackageDetails extends StatelessWidget {
  const _PackageDetails({required this.package});

  final PhotoPackage package;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          package.title,
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
        ),
        Text(
          formatAed(l10n, package.priceFils),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        const VizoGap(VizoSpacing.md),
        for (final (icon, text) in details)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: VizoSpacing.xs),
            child: Row(
              children: [
                Icon(icon, size: 20),
                const VizoGap(VizoSpacing.xs),
                Expanded(child: Text(text)),
              ],
            ),
          ),
        if ((package.description ?? '').isNotEmpty) ...[
          const VizoGap(VizoSpacing.xs),
          Text(
            package.description!,
            style: const TextStyle(fontSize: 14.5, height: 1.7),
          ),
        ],
      ],
    );
  }
}
