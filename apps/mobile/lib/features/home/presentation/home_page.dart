import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../core/providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../catalog/data/categories_repository.dart';
import '../../catalog/presentation/category_card.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final hasBackend = ref.watch(appConfigProvider).hasBackend;
    final categories = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const VizoLogo(size: 26),
        titleSpacing: VizoSpacing.md + 4,
        actions: [
          IconButton(
            tooltip: l10n.notificationsTitle,
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: () => context.push(AppRoutes.notifications),
          ),
          const VizoGap(VizoSpacing.xs),
        ],
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          VizoSpacing.md + 4,
          VizoSpacing.xs,
          VizoSpacing.md + 4,
          VizoSpacing.xl,
        ),
        children: [
          _HeroCard(title: l10n.homeGreeting, subtitle: l10n.homeSubtitle),
          const VizoGap(VizoSpacing.md),
          _SearchEntry(
            hint: l10n.searchHint,
            onTap: () => context.go(AppRoutes.explore),
          ),
          if (!hasBackend) ...[
            const VizoGap(VizoSpacing.md),
            _DevBanner(message: l10n.devBackendOffline),
          ],
          const VizoGap(VizoSpacing.lg),
          Text(
            l10n.homeCategoriesTitle,
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const VizoGap(VizoSpacing.sm),
          categories.when(
            data: (items) => GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: VizoSpacing.sm,
              crossAxisSpacing: VizoSpacing.sm,
              childAspectRatio: 1.45,
              children: [
                for (final category in items)
                  CategoryCard(
                    category: category,
                    onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.comingSoon)),
                    ),
                  ),
              ],
            ),
            loading: () => const Padding(
              padding: EdgeInsetsDirectional.all(VizoSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, stackTrace) => VizoEmptyState(
              icon: Icons.cloud_off_outlined,
              title: l10n.categoriesLoadError,
              action: OutlinedButton(
                onPressed: () => ref.invalidate(categoriesProvider),
                child: Text(l10n.retry),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The charcoal welcome card with the orange sun in its corner.
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(VizoRadii.lg),
      child: ColoredBox(
        color: VizoColors.charcoal,
        child: Stack(
          children: [
            const PositionedDirectional(
              end: -36,
              bottom: -44,
              child: ExcludeSemantics(
                child: VizoSunLens(
                  size: 132,
                  ringColor: VizoColors.charcoal,
                  centerColor: VizoColors.orange,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                VizoSpacing.lg,
                VizoSpacing.lg,
                96,
                VizoSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                  const VizoGap(VizoSpacing.xs),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: const Color(0xFFD4D4D8),
                      height: 1.5,
                    ),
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

/// Looks like a search field; opens the search tab.
class _SearchEntry extends StatelessWidget {
  const _SearchEntry({required this.hint, required this.onTap});

  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLowest,
      shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: VizoSpacing.md + 2,
            ),
            child: Row(
              children: [
                Icon(Icons.search, color: scheme.onSurfaceVariant),
                const VizoGap(VizoSpacing.sm),
                Expanded(
                  child: Text(
                    hint,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DevBanner extends StatelessWidget {
  const _DevBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(VizoRadii.md),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(VizoSpacing.sm),
        child: Row(
          children: [
            Icon(
              Icons.info_outline,
              size: 20,
              color: scheme.onTertiaryContainer,
            ),
            const VizoGap(VizoSpacing.xs),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.onTertiaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
