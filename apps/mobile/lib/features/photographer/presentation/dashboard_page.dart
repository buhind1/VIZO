import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../l10n/app_localizations.dart';
import '../../portfolio/application/portfolio_providers.dart';
import '../application/photographer_providers.dart';
import 'formatting.dart';

/// The photographer's control centre: visibility, and every part of their
/// public profile.
class PhotographerDashboardPage extends ConsumerWidget {
  const PhotographerDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
            : _DashboardBody(profile: profile),
      ),
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  const _DashboardBody({required this.profile});

  final PhotographerProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final categories = ref.watch(myCategoryIdsProvider).value ?? const <int>{};
    final areas = ref.watch(myServiceAreasProvider).value ?? const [];
    final packages = ref.watch(myPackagesProvider).value ?? const [];
    final portfolio = ref.watch(myPortfolioProvider).value ?? const [];

    return ListView(
      padding: const EdgeInsetsDirectional.all(VizoSpacing.md + 4),
      children: [
        _VisibilityCard(profile: profile),
        const VizoGap(VizoSpacing.md),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _SectionTile(
                icon: Icons.badge_outlined,
                title: l10n.sectionProProfile,
                subtitle: profile.displayName,
                route: AppRoutes.dashboardProfile,
              ),
              const Divider(height: 1),
              _SectionTile(
                icon: Icons.category_outlined,
                title: l10n.sectionCategories,
                subtitle: l10n.countSelected(categories.length),
                route: AppRoutes.dashboardCategories,
              ),
              const Divider(height: 1),
              _SectionTile(
                icon: Icons.place_outlined,
                title: l10n.sectionAreas,
                subtitle: l10n.countSelected(areas.length),
                route: AppRoutes.dashboardAreas,
              ),
              const Divider(height: 1),
              _SectionTile(
                icon: Icons.event_available_outlined,
                title: l10n.sectionBooking,
                subtitle: bookingModeLabel(l10n, profile.bookingMode),
                route: AppRoutes.dashboardBooking,
              ),
              const Divider(height: 1),
              _SectionTile(
                icon: Icons.sell_outlined,
                title: l10n.sectionPackages,
                subtitle: l10n.countSelected(packages.length),
                route: AppRoutes.dashboardPackages,
              ),
              const Divider(height: 1),
              _SectionTile(
                icon: Icons.photo_library_outlined,
                title: l10n.sectionPortfolio,
                subtitle: l10n.countSelected(portfolio.length),
                route: AppRoutes.dashboardPortfolio,
              ),
            ],
          ),
        ),
        const VizoGap(VizoSpacing.md),
        OutlinedButton.icon(
          onPressed: () => context.push(AppRoutes.photographer(profile.id)),
          icon: const Icon(Icons.visibility_outlined),
          label: Text(l10n.viewPublicProfile),
        ),
      ],
    );
  }
}

class _SectionTile extends StatelessWidget {
  const _SectionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.route,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String route;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.go(route),
    );
  }
}

class _VisibilityCard extends ConsumerWidget {
  const _VisibilityCard({required this.profile});

  final PhotographerProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final missing =
        ref.watch(publishMissingProvider).value ?? const <PublishRequirement>{};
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

    return Card(
      color: live ? VizoColors.charcoal : null,
      child: Padding(
        padding: const EdgeInsetsDirectional.all(VizoSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  live ? Icons.visibility : Icons.visibility_off_outlined,
                  color: live ? VizoColors.orange : theme.colorScheme.onSurface,
                ),
                const VizoGap(VizoSpacing.sm),
                Expanded(
                  child: Text(
                    live ? l10n.dashboardVisible : l10n.dashboardHidden,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: live ? Colors.white : null,
                    ),
                  ),
                ),
                Switch(
                  value: profile.isPublished,
                  onChanged: (canPublish || profile.isPublished)
                      ? setPublished
                      : null,
                ),
              ],
            ),
            if (rejected) ...[
              const VizoGap(VizoSpacing.xs),
              Text(
                l10n.verificationRejected,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ] else if (missing.isNotEmpty) ...[
              const VizoGap(VizoSpacing.sm),
              Text(l10n.publishMissingTitle),
              const VizoGap(VizoSpacing.xxs),
              for (final item in missing)
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: 4),
                  child: Row(
                    children: [
                      Icon(
                        Icons.circle_outlined,
                        size: 14,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const VizoGap(VizoSpacing.xs),
                      Text(switch (item) {
                        PublishRequirement.categories => l10n.missingCategories,
                        PublishRequirement.serviceAreas => l10n.missingAreas,
                        PublishRequirement.activePackage => l10n.missingPackage,
                      }),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
