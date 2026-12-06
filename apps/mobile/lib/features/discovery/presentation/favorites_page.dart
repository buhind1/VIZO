import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../core/layout.dart';
import '../../../l10n/app_localizations.dart';
import '../application/discovery_providers.dart';
import 'discovery_widgets.dart';

/// The photographers the client saved with the heart.
class FavoritesPage extends ConsumerWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final favorites = ref.watch(favoritesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.favoritesTitle)),
      body: favorites.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => VizoEmptyState(
          icon: Icons.cloud_off_outlined,
          title: l10n.errorGeneric,
          action: OutlinedButton(
            onPressed: () => ref.invalidate(favoritesProvider),
            child: Text(l10n.retry),
          ),
        ),
        data: (items) => items.isEmpty
            ? VizoEmptyState(
                icon: Icons.favorite_border_rounded,
                title: l10n.favoritesEmpty,
                message: l10n.favoritesEmptyBody,
                action: OutlinedButton(
                  onPressed: () => context.go(AppRoutes.explore),
                  child: Text(l10n.navExplore),
                ),
              )
            : ListView.separated(
                padding:
                    EdgeInsetsDirectional.only(bottom: bottomClearance(context)),
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) => PhotographerResultCard(
                  summary: items[i],
                  trailing: IconButton(
                    tooltip: l10n.removedFromFavorites,
                    icon: const Icon(
                      Icons.favorite_rounded,
                      color: VizoColors.orange,
                    ),
                    onPressed: () => toggleFavorite(
                      context,
                      ref,
                      items[i].id,
                      signedIn: true,
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
