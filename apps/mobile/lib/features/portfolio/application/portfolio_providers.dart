import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:vizo_core/vizo_core.dart';

import '../../../core/providers.dart';
import '../../auth/application/auth_providers.dart';
import '../data/portfolio_repository.dart';

final portfolioRepositoryProvider = Provider<PortfolioRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client != null) return SupabasePortfolioRepository(client);
  return ref.watch(demoBackendProvider);
});

final myPortfolioProvider = FutureProvider<List<PortfolioItem>>((ref) async {
  final user = await ref.watch(authStateProvider.future);
  if (user == null) return const [];
  return ref.watch(portfolioRepositoryProvider).fetchMyPortfolio();
});

final publicPhotographerProvider =
    FutureProvider.family<PublicPhotographer?, String>(
  (ref, id) => ref.watch(portfolioRepositoryProvider).fetchPublicPhotographer(id),
);

/// Picks photos from the device. Replaced with a fake in tests.
abstract interface class ImagePickerService {
  Future<List<PickedImage>> pickImages({required int limit});
}

class DeviceImagePicker implements ImagePickerService {
  final _picker = ImagePicker();

  @override
  Future<List<PickedImage>> pickImages({required int limit}) async {
    final files = await _picker.pickMultiImage(
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 85,
      limit: limit < 2 ? null : limit,
    );
    return [
      for (final file in files.take(limit))
        PickedImage(
          bytes: await file.readAsBytes(),
          contentType: _contentType(file.mimeType, file.name),
        ),
    ];
  }

  static String _contentType(String? mimeType, String name) {
    if (mimeType == 'image/png' || name.toLowerCase().endsWith('.png')) {
      return 'image/png';
    }
    if (mimeType == 'image/webp' || name.toLowerCase().endsWith('.webp')) {
      return 'image/webp';
    }
    return 'image/jpeg';
  }
}

final imagePickerProvider =
    Provider<ImagePickerService>((ref) => DeviceImagePicker());
