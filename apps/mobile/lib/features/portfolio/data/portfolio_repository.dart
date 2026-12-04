import 'dart:math';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vizo_core/vizo_core.dart';

/// An image the user picked, ready to upload.
class PickedImage {
  const PickedImage({required this.bytes, required this.contentType});

  final Uint8List bytes;
  final String contentType;

  String get extension => switch (contentType) {
        'image/png' => 'png',
        'image/webp' => 'webp',
        _ => 'jpg',
      };
}

/// The most images one photographer can show.
const maxPortfolioItems = 30;

/// Portfolio images, plus read access to any photographer's public page.
abstract interface class PortfolioRepository {
  Future<List<PortfolioItem>> fetchMyPortfolio();
  Future<void> addToMyPortfolio(PickedImage image);
  Future<void> deleteFromMyPortfolio(PortfolioItem item);

  /// How to draw a stored portfolio image.
  ImageProvider imageFor(PortfolioItem item);

  /// Null when the photographer does not exist or is not public.
  Future<PublicPhotographer?> fetchPublicPhotographer(String id);
}

String newImageName(String extension) {
  final random = Random.secure().nextInt(1 << 32).toRadixString(16);
  return '${DateTime.now().microsecondsSinceEpoch}-$random.$extension';
}

class SupabasePortfolioRepository implements PortfolioRepository {
  SupabasePortfolioRepository(this._client);

  final SupabaseClient _client;

  static const _bucket = 'portfolio';

  String get _uid {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw StateError('Not signed in');
    return uid;
  }

  @override
  Future<List<PortfolioItem>> fetchMyPortfolio() => _portfolioOf(_uid);

  Future<List<PortfolioItem>> _portfolioOf(String photographerId) async {
    final rows = await _client
        .from('portfolio_items')
        .select('id, storage_path, category_id, caption, sort_order')
        .eq('photographer_id', photographerId)
        .order('sort_order', ascending: true)
        .order('created_at', ascending: false);
    return rows.map(PortfolioItem.fromJson).toList(growable: false);
  }

  @override
  Future<void> addToMyPortfolio(PickedImage image) async {
    final uid = _uid;
    final path = '$uid/${newImageName(image.extension)}';
    await _client.storage.from(_bucket).uploadBinary(
          path,
          image.bytes,
          fileOptions: FileOptions(contentType: image.contentType),
        );
    try {
      await _client
          .from('portfolio_items')
          .insert({'photographer_id': uid, 'storage_path': path});
    } catch (_) {
      // Keep storage and the table in step.
      await _client.storage.from(_bucket).remove([path]);
      rethrow;
    }
  }

  @override
  Future<void> deleteFromMyPortfolio(PortfolioItem item) async {
    await _client.from('portfolio_items').delete().eq('id', item.id);
    await _client.storage.from(_bucket).remove([item.storagePath]);
  }

  @override
  ImageProvider imageFor(PortfolioItem item) => NetworkImage(
        _client.storage.from(_bucket).getPublicUrl(item.storagePath),
      );

  @override
  Future<PublicPhotographer?> fetchPublicPhotographer(String id) async {
    final row = await _client
        .from('photographer_profiles')
        .select()
        .eq('id', id)
        .maybeSingle();
    if (row == null) return null;

    final results = await Future.wait([
      _client
          .from('photographer_categories')
          .select('category_id')
          .eq('photographer_id', id),
      _client
          .from('photographer_service_areas')
          .select('emirate_code, travel_fee_fils')
          .eq('photographer_id', id),
      _client
          .from('packages')
          .select()
          .eq('photographer_id', id)
          .eq('is_active', true)
          .order('sort_order', ascending: true),
    ]);

    return PublicPhotographer(
      profile: PhotographerProfile.fromJson(row),
      categoryIds: {
        for (final r in results[0]) (r['category_id'] as num).toInt(),
      },
      serviceAreas: results[1].map(ServiceArea.fromJson).toList(),
      packages: results[2].map(PhotoPackage.fromJson).toList(),
      portfolio: await _portfolioOf(id),
    );
  }
}
