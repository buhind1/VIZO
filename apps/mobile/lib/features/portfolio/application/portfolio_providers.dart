import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:vizo_core/vizo_core.dart';

import '../../../core/providers.dart';
import '../../auth/application/auth_providers.dart';
import '../data/portfolio_repository.dart';
import '../data/video_source.dart';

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

/// Why a picked clip can't be used.
enum VideoProblem { tooLong, tooLarge, unreadable }

class VideoRejected implements Exception {
  const VideoRejected(this.problem);

  final VideoProblem problem;
}

/// Picks one short clip from the device. Replaced with a fake in tests.
abstract interface class VideoPickerService {
  /// Null when the user cancels; throws [VideoRejected] when the clip is too
  /// long, too large or can't be read.
  Future<PickedVideo?> pickVideo();
}

class DeviceVideoPicker implements VideoPickerService {
  final _picker = ImagePicker();

  @override
  Future<PickedVideo?> pickVideo() async {
    final file = await _picker.pickVideo(source: ImageSource.gallery);
    if (file == null) return null;
    if (await file.length() > maxVideoBytes) {
      throw const VideoRejected(VideoProblem.tooLarge);
    }

    final Duration length;
    final controller = pickedVideoController(file.path);
    try {
      await controller.initialize().timeout(const Duration(seconds: 20));
      length = controller.value.duration;
    } catch (_) {
      throw const VideoRejected(VideoProblem.unreadable);
    } finally {
      // Not awaited: disposing never completes if creating the player failed.
      unawaited(controller.dispose());
    }
    if (length <= Duration.zero) {
      throw const VideoRejected(VideoProblem.unreadable);
    }
    // Half a second of grace: "60 second" recordings are often 60.1.
    if (length.inMilliseconds > maxVideoSeconds * 1000 + 500) {
      throw const VideoRejected(VideoProblem.tooLong);
    }

    return PickedVideo(
      bytes: await file.readAsBytes(),
      contentType: _contentType(file.mimeType, file.name),
      durationSeconds:
          (length.inMilliseconds / 1000).round().clamp(1, maxVideoSeconds),
    );
  }

  static String _contentType(String? mimeType, String name) {
    final lower = name.toLowerCase();
    if (mimeType == 'video/quicktime' || lower.endsWith('.mov')) {
      return 'video/quicktime';
    }
    if (mimeType == 'video/webm' || lower.endsWith('.webm')) {
      return 'video/webm';
    }
    return 'video/mp4';
  }
}

final videoPickerProvider =
    Provider<VideoPickerService>((ref) => DeviceVideoPicker());

final imagePickerProvider =
    Provider<ImagePickerService>((ref) => DeviceImagePicker());
