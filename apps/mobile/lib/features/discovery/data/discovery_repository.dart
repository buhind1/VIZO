import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vizo_core/vizo_core.dart';

/// The explore feed, photographer search and favourites.
abstract interface class DiscoveryRepository {
  /// Photos from published photographers, shuffled by [seed] so that paging
  /// is stable within one visit.
  Future<List<FeedItem>> fetchFeed({
    required String seed,
    int? categoryId,
    int limit = 20,
    int offset = 0,
  });

  Future<List<PhotographerSummary>> search(
    SearchFilters filters, {
    int limit = 20,
    int offset = 0,
  });

  /// Ids of the photographers the signed-in user saved.
  Future<Set<String>> fetchFavoriteIds();

  /// The saved photographers, newest first.
  Future<List<PhotographerSummary>> fetchFavorites();

  Future<void> setFavorite(String photographerId, {required bool saved});
}

class SupabaseDiscoveryRepository implements DiscoveryRepository {
  SupabaseDiscoveryRepository(this._client);

  final SupabaseClient _client;

  String get _uid {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('Not signed in');
    return id;
  }

  @override
  Future<List<FeedItem>> fetchFeed({
    required String seed,
    int? categoryId,
    int limit = 20,
    int offset = 0,
  }) async {
    final rows = await _client.rpc<List<dynamic>>(
      'explore_feed',
      params: {
        'p_seed': seed,
        'p_category': categoryId,
        'p_limit': limit,
        'p_offset': offset,
      },
    );
    return [for (final r in rows) FeedItem.fromJson(r as Map<String, dynamic>)];
  }

  @override
  Future<List<PhotographerSummary>> search(
    SearchFilters filters, {
    int limit = 20,
    int offset = 0,
  }) async {
    final rows = await _client.rpc<List<dynamic>>(
      'search_photographers',
      params: filters.toRpc(limit: limit, offset: offset),
    );
    return [
      for (final r in rows)
        PhotographerSummary.fromJson(r as Map<String, dynamic>),
    ];
  }

  @override
  Future<Set<String>> fetchFavoriteIds() async {
    if (_client.auth.currentUser == null) return {};
    final rows = await _client
        .from('favorites')
        .select('photographer_id')
        .eq('user_id', _uid);
    return {for (final r in rows) r['photographer_id'] as String};
  }

  @override
  Future<List<PhotographerSummary>> fetchFavorites() async {
    if (_client.auth.currentUser == null) return const [];
    final rows = await _client
        .from('favorites')
        .select('photographer_id')
        .eq('user_id', _uid)
        .order('created_at', ascending: false);
    final ids = [for (final r in rows) r['photographer_id'] as String];
    if (ids.isEmpty) return const [];
    // Search returns the card details; keep the saved order.
    final found = await _client.rpc<List<dynamic>>(
      'search_photographers',
      params: {
        ...const SearchFilters().toRpc(limit: 50),
        'p_ids': ids.take(50).toList(),
      },
    );
    final byId = {
      for (final r in found)
        (r as Map<String, dynamic>)['photographer_id'] as String:
            PhotographerSummary.fromJson(r),
    };
    return [for (final id in ids) ?byId[id]];
  }

  @override
  Future<void> setFavorite(String photographerId, {required bool saved}) async {
    if (saved) {
      await _client.from('favorites').upsert(
        {'user_id': _uid, 'photographer_id': photographerId},
        ignoreDuplicates: true,
      );
    } else {
      await _client
          .from('favorites')
          .delete()
          .eq('user_id', _uid)
          .eq('photographer_id', photographerId);
    }
  }
}
