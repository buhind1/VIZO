import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vizo_core/vizo_core.dart';

/// The signed-in photographer's own professional data.
abstract interface class PhotographerRepository {
  Future<PhotographerProfile?> fetchMine();
  Future<void> updateMine(PhotographerProfile profile);

  Future<Set<int>> fetchMyCategoryIds();
  Future<void> setMyCategories(Set<int> categoryIds);

  Future<List<ServiceArea>> fetchMyServiceAreas();
  Future<void> setMyServiceAreas(List<ServiceArea> areas);

  Future<List<PhotoPackage>> fetchMyPackages();

  /// Inserts when [PhotoPackage.id] is null, otherwise updates.
  Future<void> savePackage(PhotoPackage package);
  Future<void> deletePackage(String id);
}

class SupabasePhotographerRepository implements PhotographerRepository {
  SupabasePhotographerRepository(this._client);

  final SupabaseClient _client;

  String get _uid {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw StateError('Not signed in');
    return uid;
  }

  @override
  Future<PhotographerProfile?> fetchMine() async {
    final row = await _client
        .from('photographer_profiles')
        .select()
        .eq('id', _uid)
        .maybeSingle();
    return row == null ? null : PhotographerProfile.fromJson(row);
  }

  @override
  Future<void> updateMine(PhotographerProfile profile) => _client
      .from('photographer_profiles')
      .update(profile.toUpdateJson())
      .eq('id', _uid);

  @override
  Future<Set<int>> fetchMyCategoryIds() async {
    final rows = await _client
        .from('photographer_categories')
        .select('category_id')
        .eq('photographer_id', _uid);
    return {for (final r in rows) (r['category_id'] as num).toInt()};
  }

  @override
  Future<void> setMyCategories(Set<int> categoryIds) async {
    final uid = _uid;
    await _client
        .from('photographer_categories')
        .delete()
        .eq('photographer_id', uid);
    if (categoryIds.isEmpty) return;
    await _client.from('photographer_categories').insert([
      for (final id in categoryIds) {'photographer_id': uid, 'category_id': id},
    ]);
  }

  @override
  Future<List<ServiceArea>> fetchMyServiceAreas() async {
    final rows = await _client
        .from('photographer_service_areas')
        .select('emirate_code, travel_fee_fils')
        .eq('photographer_id', _uid);
    return rows.map(ServiceArea.fromJson).toList(growable: false);
  }

  @override
  Future<void> setMyServiceAreas(List<ServiceArea> areas) async {
    final uid = _uid;
    await _client
        .from('photographer_service_areas')
        .delete()
        .eq('photographer_id', uid);
    if (areas.isEmpty) return;
    await _client.from('photographer_service_areas').insert([
      for (final a in areas)
        {
          'photographer_id': uid,
          'emirate_code': a.emirateCode,
          'travel_fee_fils': a.travelFeeFils,
        },
    ]);
  }

  @override
  Future<List<PhotoPackage>> fetchMyPackages() async {
    final rows = await _client
        .from('packages')
        .select()
        .eq('photographer_id', _uid)
        .order('sort_order', ascending: true)
        .order('created_at', ascending: true);
    return rows.map(PhotoPackage.fromJson).toList(growable: false);
  }

  @override
  Future<void> savePackage(PhotoPackage package) async {
    final id = package.id;
    if (id == null) {
      await _client
          .from('packages')
          .insert({...package.toJson(), 'photographer_id': _uid});
    } else {
      await _client.from('packages').update(package.toJson()).eq('id', id);
    }
  }

  @override
  Future<void> deletePackage(String id) =>
      _client.from('packages').delete().eq('id', id);
}
