import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vizo_core/vizo_core.dart';

import '../../../core/providers.dart';
import '../../auth/application/auth_providers.dart';
import '../data/photographer_repository.dart';

final photographerRepositoryProvider = Provider<PhotographerRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client != null) return SupabasePhotographerRepository(client);
  return ref.watch(demoBackendProvider);
});

final myPhotographerProfileProvider =
    FutureProvider<PhotographerProfile?>((ref) async {
  final user = await ref.watch(authStateProvider.future);
  if (user == null) return null;
  return ref.watch(photographerRepositoryProvider).fetchMine();
});

final myCategoryIdsProvider = FutureProvider<Set<int>>((ref) async {
  final user = await ref.watch(authStateProvider.future);
  if (user == null) return const <int>{};
  return ref.watch(photographerRepositoryProvider).fetchMyCategoryIds();
});

final myServiceAreasProvider = FutureProvider<List<ServiceArea>>((ref) async {
  final user = await ref.watch(authStateProvider.future);
  if (user == null) return const [];
  return ref.watch(photographerRepositoryProvider).fetchMyServiceAreas();
});

final myPackagesProvider = FutureProvider<List<PhotoPackage>>((ref) async {
  final user = await ref.watch(authStateProvider.future);
  if (user == null) return const [];
  return ref.watch(photographerRepositoryProvider).fetchMyPackages();
});

/// What is still missing before the profile may be shown to clients.
final publishMissingProvider =
    FutureProvider<Set<PublishRequirement>>((ref) async {
  final categories = await ref.watch(myCategoryIdsProvider.future);
  final areas = await ref.watch(myServiceAreasProvider.future);
  final packages = await ref.watch(myPackagesProvider.future);
  return missingForPublish(
    categoryCount: categories.length,
    serviceAreaCount: areas.length,
    activePackageCount: packages.where((p) => p.isActive).length,
  );
});
