import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vizo_core/vizo_core.dart';

import '../../../core/providers.dart';
import '../../auth/application/auth_providers.dart';
import '../data/availability_repository.dart';

final availabilityRepositoryProvider = Provider<AvailabilityRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client != null) return SupabaseAvailabilityRepository(client);
  return ref.watch(demoBackendProvider);
});

/// Today's date; overridden in tests.
final todayProvider = Provider<DateTime>((ref) => dateOnly(DateTime.now()));

/// One month of a photographer's calendar, keyed by (photographer, month).
final monthAvailabilityProvider = FutureProvider.family<
    Map<DateTime, DayAvailability>, (String, DateTime)>((ref, key) async {
  final (id, month) = key;
  final first = DateTime(month.year, month.month);
  final last = DateTime(month.year, month.month + 1, 0);
  final days = await ref
      .watch(availabilityRepositoryProvider)
      .fetchAvailability(id, first, last);
  return {for (final d in days) dateOnly(d.day): d};
});
