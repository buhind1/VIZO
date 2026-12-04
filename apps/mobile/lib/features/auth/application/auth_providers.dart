import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vizo_core/vizo_core.dart';

import '../../../core/providers.dart';
import '../data/auth_repository.dart';
import '../data/demo_backend.dart';

/// One in-memory backend per app session, used when there is no Supabase.
final demoBackendProvider = Provider<DemoBackend>((ref) => DemoBackend());

/// True when the app runs on the in-memory demo backend.
final isDemoModeProvider = Provider<bool>(
  (ref) => ref.watch(supabaseClientProvider) == null,
);

final _supabaseAuthProvider = Provider<SupabaseAuthRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client == null ? null : SupabaseAuthRepository(client);
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final AuthRepository? supabase = ref.watch(_supabaseAuthProvider);
  return supabase ?? ref.watch(demoBackendProvider);
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final ProfileRepository? supabase = ref.watch(_supabaseAuthProvider);
  return supabase ?? ref.watch(demoBackendProvider);
});

/// The signed-in user, or null.
final authStateProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);

/// The signed-in user's profile, or null when signed out.
final myProfileProvider = FutureProvider<UserProfile?>((ref) async {
  final user = await ref.watch(authStateProvider.future);
  if (user == null) return null;
  return ref.watch(profileRepositoryProvider).fetchMyProfile();
});
