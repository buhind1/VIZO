import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_ui/vizo_ui.dart';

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
      appBar: AppBar(title: Text(l10n.appTitle)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(VizoSpacing.md),
        children: [
          if (!hasBackend) ...[
            _DevBanner(message: l10n.devBackendOffline),
            const VizoGap(VizoSpacing.md),
          ],
          Text(l10n.homeGreeting, style: theme.textTheme.headlineSmall),
          const VizoGap(VizoSpacing.xs),
          Text(
            l10n.homeSubtitle,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const VizoGap(VizoSpacing.lg),
          Text(l10n.homeCategoriesTitle, style: theme.textTheme.titleLarge),
          const VizoGap(VizoSpacing.sm),
          categories.when(
            data: (items) => GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: VizoSpacing.sm,
              crossAxisSpacing: VizoSpacing.sm,
              childAspectRatio: 1.4,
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
            Icon(Icons.developer_mode, color: scheme.onTertiaryContainer),
            const VizoGap(VizoSpacing.xs),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: scheme.onTertiaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
