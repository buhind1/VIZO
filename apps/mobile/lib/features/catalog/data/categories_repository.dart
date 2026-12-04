import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vizo_core/vizo_core.dart';

import '../../../core/providers.dart';

/// Reads photography categories from `public.categories`.
class CategoriesRepository {
  CategoriesRepository(this._client);

  final SupabaseClient? _client;

  Future<List<PhotoCategory>> fetchActive() async {
    final client = _client;
    if (client == null) return sampleCategories;

    final rows = await client
        .from('categories')
        .select('id, slug, name_ar, name_en, icon, sort_order, is_active')
        .eq('is_active', true)
        .order('sort_order', ascending: true);

    return rows.map(PhotoCategory.fromJson).toList(growable: false);
  }
}

/// Mirrors the categories seeded by the foundation migration. Used only when
/// the app runs without a backend (UI development and widget tests).
const sampleCategories = <PhotoCategory>[
  PhotoCategory(
    id: 1,
    slug: 'weddings',
    name: LocalizedText(ar: 'أعراس', en: 'Weddings'),
    icon: 'favorite',
    sortOrder: 1,
  ),
  PhotoCategory(
    id: 2,
    slug: 'kids',
    name: LocalizedText(ar: 'أطفال', en: 'Kids'),
    icon: 'child_care',
    sortOrder: 2,
  ),
  PhotoCategory(
    id: 3,
    slug: 'products',
    name: LocalizedText(ar: 'منتجات', en: 'Products'),
    icon: 'inventory_2',
    sortOrder: 3,
  ),
  PhotoCategory(
    id: 4,
    slug: 'food',
    name: LocalizedText(ar: 'مطاعم', en: 'Food & Restaurants'),
    icon: 'restaurant',
    sortOrder: 4,
  ),
  PhotoCategory(
    id: 5,
    slug: 'fashion',
    name: LocalizedText(ar: 'أزياء', en: 'Fashion'),
    icon: 'checkroom',
    sortOrder: 5,
  ),
  PhotoCategory(
    id: 6,
    slug: 'portraits',
    name: LocalizedText(ar: 'جلسات تصوير شخصية', en: 'Portraits'),
    icon: 'portrait',
    sortOrder: 6,
  ),
  PhotoCategory(
    id: 7,
    slug: 'events',
    name: LocalizedText(ar: 'مناسبات', en: 'Events'),
    icon: 'celebration',
    sortOrder: 7,
  ),
];

final categoriesRepositoryProvider = Provider<CategoriesRepository>(
  (ref) => CategoriesRepository(ref.watch(supabaseClientProvider)),
);

final categoriesProvider = FutureProvider<List<PhotoCategory>>(
  (ref) => ref.watch(categoriesRepositoryProvider).fetchActive(),
);
