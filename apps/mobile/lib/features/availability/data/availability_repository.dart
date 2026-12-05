import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vizo_core/vizo_core.dart';

/// A photographer's calendar: free photographers per day and closed days.
abstract interface class AvailabilityRepository {
  /// Days from [from] to [to] inclusive (at most 63 days).
  Future<List<DayAvailability>> fetchAvailability(
    String photographerId,
    DateTime from,
    DateTime to,
  );

  /// Closes or reopens one of the signed-in photographer's days.
  Future<void> setDayClosed(DateTime day, {required bool closed});
}

class SupabaseAvailabilityRepository implements AvailabilityRepository {
  SupabaseAvailabilityRepository(this._client);

  final SupabaseClient _client;

  static String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Future<List<DayAvailability>> fetchAvailability(
    String photographerId,
    DateTime from,
    DateTime to,
  ) async {
    final rows = await _client.rpc<List<dynamic>>(
      'photographer_availability',
      params: {
        'p_photographer_id': photographerId,
        'p_from': _date(from),
        'p_to': _date(to),
      },
    );
    return [
      for (final r in rows) DayAvailability.fromJson(r as Map<String, dynamic>),
    ];
  }

  @override
  Future<void> setDayClosed(DateTime day, {required bool closed}) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw StateError('Not signed in');
    if (closed) {
      await _client.from('photographer_closed_days').upsert(
        {'photographer_id': uid, 'day': _date(day)},
        ignoreDuplicates: true,
      );
    } else {
      await _client
          .from('photographer_closed_days')
          .delete()
          .eq('photographer_id', uid)
          .eq('day', _date(day));
    }
  }
}
