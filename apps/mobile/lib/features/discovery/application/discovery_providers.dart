import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vizo_core/vizo_core.dart';

import '../../../core/providers.dart';
import '../../auth/application/auth_providers.dart';
import '../data/discovery_repository.dart';

final discoveryRepositoryProvider = Provider<DiscoveryRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client != null) return SupabaseDiscoveryRepository(client);
  return ref.watch(demoBackendProvider);
});

/// A new shuffle every time the app starts; stable while it runs so the
/// feed pages line up.
final feedSeedProvider =
    Provider<String>((ref) => Random().nextInt(1 << 30).toString());

/// The signed-in user's saved photographers, by id.
class FavoriteIds extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() async {
    final user = await ref.watch(authStateProvider.future);
    if (user == null) return <String>{};
    return ref.watch(discoveryRepositoryProvider).fetchFavoriteIds();
  }

  /// Saves or removes [photographerId]; returns whether it is now saved.
  Future<bool> toggle(String photographerId) async {
    final current = {...?state.value};
    final save = !current.contains(photographerId);
    if (save) {
      current.add(photographerId);
    } else {
      current.remove(photographerId);
    }
    state = AsyncData(current);
    try {
      await ref
          .read(discoveryRepositoryProvider)
          .setFavorite(photographerId, saved: save);
    } catch (_) {
      ref.invalidateSelf();
      rethrow;
    }
    ref.invalidate(favoritesProvider);
    return save;
  }
}

final favoriteIdsProvider =
    AsyncNotifierProvider<FavoriteIds, Set<String>>(FavoriteIds.new);

final favoritesProvider =
    FutureProvider<List<PhotographerSummary>>((ref) async {
  final user = await ref.watch(authStateProvider.future);
  if (user == null) return const [];
  return ref.watch(discoveryRepositoryProvider).fetchFavorites();
});

/// Recent searches, newest first (kept for this session).
class RecentSearches extends Notifier<List<String>> {
  @override
  List<String> build() => const [];

  void add(String query) {
    final q = query.trim();
    if (q.isEmpty) return;
    state = [q, ...state.where((s) => s != q)].take(6).toList();
  }
}

final recentSearchesProvider =
    NotifierProvider<RecentSearches, List<String>>(RecentSearches.new);

/// Home: the best matches among published photographers.
final homeFeaturedProvider = FutureProvider<List<PhotographerSummary>>(
  (ref) => ref
      .watch(discoveryRepositoryProvider)
      .search(const SearchFilters(), limit: 10),
);

/// Home: photographers by rating, highest first.
final homeTopRatedProvider = FutureProvider<List<PhotographerSummary>>(
  (ref) => ref
      .watch(discoveryRepositoryProvider)
      .search(const SearchFilters(sort: SearchSort.rating), limit: 10),
);
