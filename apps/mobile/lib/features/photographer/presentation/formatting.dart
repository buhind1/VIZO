import 'package:vizo_core/vizo_core.dart';

import '../../../l10n/app_localizations.dart';

/// Choices offered in the booking settings and package editor.
abstract final class PhotographerOptions {
  static const responseWindowHours = [12, 24, 48];
  static const minNoticeHours = [0, 12, 24, 48, 72, 168];
  static const maxAdvanceDays = [30, 90, 180, 365];
  static const bufferMinutes = [0, 15, 30, 45, 60, 90, 120];
  static const packageDurations = [30, 60, 90, 120, 180, 240, 300, 360, 480, 600, 720];
}

String formatAed(AppLocalizations l10n, int fils) =>
    l10n.aedAmount(formatFilsAsAed(fils));

String formatMinutes(AppLocalizations l10n, int minutes) {
  if (minutes == 0) return l10n.none;
  if (minutes < 60) return l10n.minutesCount(minutes);
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (rest == 0) return l10n.hoursCount(hours);
  return l10n.andJoin(l10n.hoursCount(hours), l10n.minutesCount(rest));
}

String formatNoticeHours(AppLocalizations l10n, int hours) {
  if (hours == 0) return l10n.noMinimum;
  if (hours % 24 == 0) return l10n.daysCount(hours ~/ 24);
  return l10n.hoursCount(hours);
}

String formatAdvanceDays(AppLocalizations l10n, int days) {
  if (days >= 365) return l10n.oneYear;
  if (days % 30 == 0) return l10n.monthsCount(days ~/ 30);
  return l10n.daysCount(days);
}

String bookingModeLabel(AppLocalizations l10n, BookingMode mode) =>
    switch (mode) {
      BookingMode.instant => l10n.instantBooking,
      BookingMode.request => l10n.bookingModeRequest,
    };
