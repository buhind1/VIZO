/// One day of a photographer's calendar (`public.photographer_availability`).
class DayAvailability {
  const DayAvailability({
    required this.day,
    required this.capacity,
    required this.available,
    this.closed = false,
    this.holiday = false,
  });

  factory DayAvailability.fromJson(Map<String, dynamic> json) =>
      DayAvailability(
        day: DateTime.parse(json['day'] as String),
        capacity: (json['capacity'] as num).toInt(),
        available: (json['available'] as num).toInt(),
        closed: json['closed'] as bool? ?? false,
        holiday: json['holiday'] as bool? ?? false,
      );

  /// A date with no time part.
  final DateTime day;

  /// The team size: how many bookings the day can take.
  final int capacity;

  /// Photographers still free that day.
  final int available;

  /// The photographer closed this day. Only ever true in their own view.
  final bool closed;

  /// One of the photographer's recurring holidays (their view only).
  final bool holiday;

  int get booked => (capacity - available).clamp(0, capacity);
}

/// How a day is shown; the colours follow the approved design.
enum DayTone {
  /// Before today.
  past,

  /// Closed by the photographer (their view only).
  closed,

  /// A recurring holiday (their view only).
  holiday,

  /// Every photographer is booked, or the day cannot be booked.
  full,

  /// Only one photographer is left.
  last,

  /// Some photographers are booked.
  some,

  /// The whole team is free.
  allFree,
}

DayTone dayTone(DayAvailability d, DateTime today) {
  final t = DateTime(today.year, today.month, today.day);
  if (d.day.isBefore(t)) return DayTone.past;
  if (d.holiday) return DayTone.holiday;
  if (d.closed) return DayTone.closed;
  if (d.available <= 0) return DayTone.full;
  if (d.available >= d.capacity) return DayTone.allFree;
  if (d.available == 1) return DayTone.last;
  return DayTone.some;
}

/// Midnight on [d].
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
