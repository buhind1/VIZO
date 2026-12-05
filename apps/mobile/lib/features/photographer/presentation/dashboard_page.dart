import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../core/layout.dart';
import '../../../core/widgets/plain_rows.dart';
import '../../../l10n/app_localizations.dart';
import '../../portfolio/application/portfolio_providers.dart';
import '../application/photographer_providers.dart';
import 'formatting.dart';

const _missingColor = Color(0xFFB85A12);
const _doneColor = VizoColors.success;

/// The photographer's control centre (design F1): segmented tabs, key
/// numbers, visibility, and what is still missing.
class PhotographerDashboardPage extends ConsumerStatefulWidget {
  const PhotographerDashboardPage({super.key});

  @override
  ConsumerState<PhotographerDashboardPage> createState() =>
      _PhotographerDashboardPageState();
}

class _PhotographerDashboardPageState
    extends ConsumerState<PhotographerDashboardPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profileAsync = ref.watch(myPhotographerProfileProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.photographerDashboard)),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => VizoEmptyState(
          icon: Icons.cloud_off_outlined,
          title: l10n.errorGeneric,
          action: OutlinedButton(
            onPressed: () => ref.invalidate(myPhotographerProfileProvider),
            child: Text(l10n.retry),
          ),
        ),
        data: (profile) => profile == null
            ? VizoEmptyState(
                icon: Icons.photo_camera_outlined,
                title: l10n.errorGeneric,
              )
            : ListView(
                padding: EdgeInsetsDirectional.only(
                  top: VizoSpacing.xs,
                  bottom: bottomClearance(context),
                ),
                children: [
                  _Segmented(
                    labels: [l10n.tabOverview, l10n.tabMyProfile, l10n.tabBookings],
                    selected: _tab,
                    onChanged: (i) => setState(() => _tab = i),
                  ),
                  const VizoGap(VizoSpacing.md),
                  switch (_tab) {
                    0 => _Overview(profile: profile),
                    1 => _MyProfile(profile: profile),
                    _ => Padding(
                        padding: const EdgeInsetsDirectional.only(
                          top: VizoSpacing.xl,
                        ),
                        child: VizoEmptyState(
                          icon: Icons.event_note_outlined,
                          title: l10n.noBookingRequests,
                          message: l10n.noBookingRequestsMessage,
                        ),
                      ),
                  },
                ],
              ),
      ),
    );
  }
}

/// iOS-style segmented control.
class _Segmented extends StatelessWidget {
  const _Segmented({
    required this.labels,
    required this.selected,
    required this.onChanged,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: VizoSpacing.lg),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.onSurface.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(VizoRadii.md),
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: Semantics(
                    selected: i == selected,
                    button: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: i == selected
                              ? scheme.surfaceContainerLowest
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(VizoRadii.sm),
                          boxShadow: i == selected
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.08),
                                    blurRadius: 3,
                                    offset: const Offset(0, 1),
                                  ),
                                ]
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          labels[i],
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight:
                                i == selected ? FontWeight.w600 : FontWeight.w400,
                            color: i == selected
                                ? scheme.onSurface
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One part of the profile and whether it is complete.
class _Part {
  const _Part(this.icon, this.label, this.route, {required this.done});

  final IconData icon;
  final String label;
  final String route;
  final bool done;
}

List<_Part> _parts(
  AppLocalizations l10n,
  PhotographerProfile profile, {
  required int categories,
  required int areas,
  required int activePackages,
  required int photos,
}) =>
    [
      _Part(
        Icons.badge_outlined,
        l10n.sectionProProfile,
        AppRoutes.dashboardProfile,
        done: profile.baseEmirate != null,
      ),
      _Part(
        Icons.category_outlined,
        l10n.sectionCategories,
        AppRoutes.dashboardCategories,
        done: categories > 0,
      ),
      _Part(
        Icons.place_outlined,
        l10n.sectionAreas,
        AppRoutes.dashboardAreas,
        done: areas > 0,
      ),
      _Part(
        Icons.sell_outlined,
        l10n.sectionPackages,
        AppRoutes.dashboardPackages,
        done: activePackages > 0,
      ),
      _Part(
        Icons.photo_library_outlined,
        l10n.sectionPortfolio,
        AppRoutes.dashboardPortfolio,
        done: photos > 0,
      ),
    ];

class _Overview extends ConsumerWidget {
  const _Overview({required this.profile});

  final PhotographerProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final categories = ref.watch(myCategoryIdsProvider).value ?? const <int>{};
    final areas = ref.watch(myServiceAreasProvider).value ?? const [];
    final packages = ref.watch(myPackagesProvider).value ?? const [];
    final photos = ref.watch(myPortfolioProvider).value ?? const [];
    final activePackages = packages.where((p) => p.isActive).length;

    final parts = _parts(
      l10n,
      profile,
      categories: categories.length,
      areas: areas.length,
      activePackages: activePackages,
      photos: photos.length,
    );
    final missing = parts.where((p) => !p.done).toList();
    final done = parts.where((p) => p.done).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: VizoSpacing.lg,
          ),
          child: Row(
            children: [
              _Kpi(label: l10n.kpiPackages, value: '$activePackages'),
              const VizoGap(VizoSpacing.xs),
              _Kpi(label: l10n.kpiPhotos, value: '${photos.length}'),
              const VizoGap(VizoSpacing.xs),
              _Kpi(
                label: l10n.kpiRating,
                value: profile.ratingCount == 0
                    ? l10n.newPhotographer
                    : profile.ratingAvg.toStringAsFixed(1),
              ),
            ],
          ),
        ),
        const VizoGap(VizoSpacing.sm),
        _VisibilityRow(profile: profile),
        const PlainDivider(),
        if (missing.isNotEmpty) ...[
          PlainSectionTitle(l10n.sectionToComplete(done.length, parts.length)),
          for (final p in missing)
            PlainRow(
              icon: p.icon,
              label: p.label,
              value: l10n.statusMissing,
              valueColor: _missingColor,
              onTap: () => context.go(p.route),
            ),
        ],
        if (done.isNotEmpty) ...[
          PlainSectionTitle(l10n.statusDone),
          for (final p in done)
            PlainRow(
              icon: p.icon,
              label: p.label,
              value: '✓',
              valueColor: _doneColor,
              onTap: () => context.go(p.route),
            ),
        ],
      ],
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(VizoRadii.md),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.all(VizoSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const VizoGap(VizoSpacing.xxs),
              Text(
                value,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VisibilityRow extends ConsumerWidget {
  const _VisibilityRow({required this.profile});

  final PhotographerProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final missing = ref.watch(publishMissingProvider).value ??
        const <PublishRequirement>{};
    final rejected = profile.verification == VerificationStatus.rejected;
    final canPublish = missing.isEmpty && !rejected;
    final live = profile.isPublished && !rejected;

    Future<void> setPublished(bool value) async {
      final messenger = ScaffoldMessenger.of(context);
      try {
        await ref
            .read(photographerRepositoryProvider)
            .updateMine(profile.copyWith(isPublished: value));
        ref.invalidate(myPhotographerProfileProvider);
      } catch (_) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
      }
    }

    final subtitle = rejected
        ? l10n.verificationRejected
        : live
            ? l10n.liveNow
            : missing.isEmpty
                ? l10n.readyToPublish
                : l10n.sectionsLeft(missing.length);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        VizoSpacing.lg,
        VizoSpacing.xs,
        VizoSpacing.md,
        VizoSpacing.xs,
      ),
      child: Row(
        children: [
          Icon(
            live ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            size: 22,
            color: live ? _doneColor : theme.colorScheme.onSurfaceVariant,
          ),
          const VizoGap(VizoSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  live ? l10n.dashboardVisible : l10n.dashboardHidden,
                  style: theme.textTheme.bodyLarge,
                ),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: rejected
                        ? theme.colorScheme.error
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: profile.isPublished,
            onChanged:
                (canPublish || profile.isPublished) ? setPublished : null,
          ),
        ],
      ),
    );
  }
}

class _MyProfile extends ConsumerWidget {
  const _MyProfile({required this.profile});

  final PhotographerProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final categories = ref.watch(myCategoryIdsProvider).value ?? const <int>{};
    final areas = ref.watch(myServiceAreasProvider).value ?? const [];
    final packages = ref.watch(myPackagesProvider).value ?? const [];
    final photos = ref.watch(myPortfolioProvider).value ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlainRow(
          icon: Icons.badge_outlined,
          label: l10n.sectionProProfile,
          value: profile.displayName,
          onTap: () => context.go(AppRoutes.dashboardProfile),
        ),
        PlainRow(
          icon: Icons.category_outlined,
          label: l10n.sectionCategories,
          value: l10n.countSelected(categories.length),
          onTap: () => context.go(AppRoutes.dashboardCategories),
        ),
        PlainRow(
          icon: Icons.place_outlined,
          label: l10n.sectionAreas,
          value: l10n.countSelected(areas.length),
          onTap: () => context.go(AppRoutes.dashboardAreas),
        ),
        const PlainDivider(),
        PlainRow(
          icon: Icons.sell_outlined,
          label: l10n.sectionPackages,
          value: l10n.countSelected(packages.length),
          onTap: () => context.go(AppRoutes.dashboardPackages),
        ),
        PlainRow(
          icon: Icons.photo_library_outlined,
          label: l10n.sectionPortfolio,
          value: l10n.photosCount(photos.length),
          onTap: () => context.go(AppRoutes.dashboardPortfolio),
        ),
        PlainRow(
          icon: Icons.event_available_outlined,
          label: l10n.sectionBooking,
          value: bookingModeLabel(l10n, profile.bookingMode),
          onTap: () => context.go(AppRoutes.dashboardBooking),
        ),
        const PlainDivider(),
        PlainRow(
          icon: Icons.visibility_outlined,
          label: l10n.viewPublicProfile,
          onTap: () => context.push(AppRoutes.photographer(profile.id)),
        ),
      ],
    );
  }
}
