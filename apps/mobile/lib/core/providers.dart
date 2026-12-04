import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vizo_core/vizo_core.dart';

/// Provided in `bootstrap()` (and in tests) with `overrideWithValue`.
final appConfigProvider = Provider<AppConfig>(
  (ref) => throw UnimplementedError('appConfigProvider must be overridden'),
);

/// Provided in `bootstrap()` (and in tests) with `overrideWithValue`.
final settingsStorageProvider = Provider<SettingsStorage>(
  (ref) =>
      throw UnimplementedError('settingsStorageProvider must be overridden'),
);

/// Null when the app runs without backend settings (UI-only development and
/// widget tests). Repositories fall back to sample data in that case.
final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  final config = ref.watch(appConfigProvider);
  return config.hasBackend ? Supabase.instance.client : null;
});
