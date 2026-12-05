import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../l10n/app_localizations.dart';
import '../../availability/application/availability_providers.dart';
import '../../availability/presentation/availability_calendar.dart';

/// "إدارة حجوزاتي": the month at a glance, with the number of free
/// photographers on each day, and closing or reopening a day.
class ManageBookingsTab extends ConsumerStatefulWidget {
  const ManageBookingsTab({required this.profile, super.key});

  final PhotographerProfile profile;

  @override
  ConsumerState<ManageBookingsTab> createState() => _ManageBookingsTabState();
}

class _ManageBookingsTabState extends ConsumerState<ManageBookingsTab> {
  late final DateTime _today = ref.read(todayProvider);
  late DateTime _month = DateTime(_today.year, _today.month);
  late DateTime _selected = _today;
  bool _busy = false;

  (String, DateTime) get _key => (widget.profile.id, _month);

  void _moveMonth(int by) => setState(() {
        _month = DateTime(_month.year, _month.month + by);
        final firstOpen = _month.year == _today.year && _month.month == _today.month
            ? _today
            : _month;
        _selected = firstOpen;
      });

  Future<void> _toggleClosed(DayAvailability day) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await ref
          .read(availabilityRepositoryProvider)
          .setDayClosed(day.day, closed: !day.closed);
      ref.invalidate(monthAvailabilityProvider(_key));
      messenger.showSnackBar(SnackBar(
        content: Text(day.closed ? l10n.dayReopenedDone : l10n.dayClosedDone),
      ));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final profile = widget.profile;
    final daysAsync = ref.watch(monthAvailabilityProvider(_key));
    final days = daysAsync.value ?? const <DateTime, DayAvailability>{};
    final canGoBack = _month.isAfter(DateTime(_today.year, _today.month));

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: VizoSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: VizoSpacing.xs,
            ),
            child: Row(
              children: [
                Icon(
                  profile.worksAlone
                      ? Icons.person_outline
                      : Icons.groups_outlined,
                  size: 20,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const VizoGap(VizoSpacing.xs),
                Expanded(
                  child: Text(
                    profile.worksAlone
                        ? l10n.workSoloSummary
                        : l10n.teamSummary(profile.teamSize),
                    style: TextStyle(
                      fontSize: 13,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const VizoGap(VizoSpacing.sm),
          MonthHeader(
            month: _month,
            onPrevious: canGoBack ? () => _moveMonth(-1) : null,
            onNext: () => _moveMonth(1),
            trailing: RoundIconButton(
              icon: Icons.tune_rounded,
              tooltip: l10n.sectionBooking,
              onPressed: () => context.go(AppRoutes.dashboardBooking),
            ),
          ),
          const VizoGap(VizoSpacing.sm),
          if (daysAsync.isLoading && days.isEmpty)
            const Padding(
              padding: EdgeInsets.all(VizoSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (daysAsync.hasError && days.isEmpty)
            VizoEmptyState(
              icon: Icons.cloud_off_outlined,
              title: l10n.errorGeneric,
              action: OutlinedButton(
                onPressed: () =>
                    ref.invalidate(monthAvailabilityProvider(_key)),
                child: Text(l10n.retry),
              ),
            )
          else ...[
            AvailabilityGrid(
              month: _month,
              days: days,
              today: _today,
              style: CalendarStyle.owner,
              selected: _selected,
              onSelect: (d) => setState(() => _selected = d),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: VizoSpacing.xs,
              ),
              child: ColorKeyLine(
                text: l10n.ownerKeyLine,
                entries: [
                  if (profile.worksAlone)
                    (toneNumber(1, DayTone.allFree), l10n.keySoloFree)
                  else ...[
                    (
                      toneNumber(profile.teamSize, DayTone.allFree),
                      l10n.keyAllFree,
                    ),
                    if (profile.teamSize > 2)
                      (
                        toneNumber(profile.teamSize - 1, DayTone.some),
                        l10n.keySome,
                      ),
                    (toneNumber(1, DayTone.last), l10n.keyLast),
                  ],
                  (fullMark(), l10n.keyFull),
                  (closedMark(context), l10n.keyClosed),
                  (holidayMark(context), l10n.keyHoliday),
                ],
              ),
            ),
            if (days[_selected] case final day?)
              _DayDetails(
                day: day,
                busy: _busy,
                onToggleClosed: () => _toggleClosed(day),
              ),
          ],
        ],
      ),
    );
  }
}

class _DayDetails extends StatelessWidget {
  const _DayDetails({
    required this.day,
    required this.busy,
    required this.onToggleClosed,
  });

  final DayAvailability day;
  final bool busy;
  final VoidCallback onToggleClosed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        VizoSpacing.xs,
        VizoSpacing.sm,
        VizoSpacing.xs,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      longDate(l10n, day.day),
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      day.holiday
                          ? l10n.dayHolidayNote
                          : day.closed
                              ? l10n.dayClosedNote
                              : l10n.dayStatus(day.booked, day.available),
                      style: TextStyle(fontSize: 12.5, color: muted),
                    ),
                  ],
                ),
              ),
              const VizoGap(VizoSpacing.xs),
              if (day.holiday)
                TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: () => context.go(AppRoutes.dashboardHolidays),
                  child: Text(l10n.editHolidays),
                )
              else
              OutlinedButton.icon(
                // The theme makes buttons full width; this one sits in a row.
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                onPressed: busy ? null : onToggleClosed,
                icon: Icon(
                  day.closed ? Icons.lock_open_outlined : Icons.lock_outline,
                  size: 16,
                ),
                label: Text(day.closed ? l10n.reopenDay : l10n.closeDay),
              ),
            ],
          ),
          const VizoGap(VizoSpacing.md),
          Wrap(
            spacing: 6,
            runSpacing: VizoSpacing.sm,
            children: [
              for (var i = 0; i < day.capacity; i++)
                _Slot(number: i + 1, booked: i < day.booked),
            ],
          ),
        ],
      ),
    );
  }
}

/// One photographer of the team on the selected day.
class _Slot extends StatelessWidget {
  const _Slot({required this.number, required this.booked});

  final int number;
  final bool booked;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Semantics(
      label:
          '${l10n.photographerNumber(number)}: ${booked ? l10n.slotBooked : l10n.slotFree}',
      excludeSemantics: true,
      child: SizedBox(
        width: 40,
        child: Column(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: booked ? VizoColors.charcoal : null,
                border: booked
                    ? null
                    : Border.all(color: const Color(0xFFCFC8BD), width: 1.4),
              ),
              child: Icon(
                Icons.photo_camera_outlined,
                size: 16,
                color: booked ? Colors.white : muted,
              ),
            ),
            const VizoGap(VizoSpacing.xxs),
            Text('$number', style: TextStyle(fontSize: 11, color: muted)),
          ],
        ),
      ),
    );
  }
}
