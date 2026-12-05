import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../core/layout.dart';
import '../../../l10n/app_localizations.dart';
import '../../availability/application/availability_providers.dart';
import '../../availability/presentation/availability_calendar.dart';
import '../application/photographer_providers.dart';
import 'editors.dart';

/// Recurring holidays (design K1): weekly days of the week or monthly days
/// of the month, with a sentence and a month preview of the choice.
class HolidaysPage extends ConsumerWidget {
  const HolidaysPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.recurringHolidays)),
      body: whenLoaded(
        context,
        ref.watch(myPhotographerProfileProvider),
        (profile) => profile == null
            ? const SizedBox.shrink()
            : _HolidaysForm(initial: profile),
      ),
    );
  }
}

class _HolidaysForm extends ConsumerStatefulWidget {
  const _HolidaysForm({required this.initial});

  final PhotographerProfile initial;

  @override
  ConsumerState<_HolidaysForm> createState() => _HolidaysFormState();
}

class _HolidaysFormState extends ConsumerState<_HolidaysForm> {
  late HolidayMode _mode = widget.initial.holidayMode;

  // Each mode keeps its own picks while switching back and forth.
  late final Map<HolidayMode, Set<int>> _days = {
    HolidayMode.weekly: widget.initial.holidayMode == HolidayMode.weekly
        ? {...widget.initial.holidayDays}
        : <int>{},
    HolidayMode.monthly: widget.initial.holidayMode == HolidayMode.monthly
        ? {...widget.initial.holidayDays}
        : <int>{},
  };
  bool _busy = false;

  Set<int> get _picked => _days[_mode]!;

  PhotographerProfile get _preview => widget.initial.copyWith(
        holidayMode: _mode,
        holidayDays: _picked.toList()..sort(),
      );

  void _toggle(int d) => setState(() {
        if (!_picked.remove(d)) _picked.add(d);
      });

  Future<void> _save() async {
    setState(() => _busy = true);
    await saveAndClose(context, () async {
      final saved =
          await ref.read(myPhotographerProfileProvider.future) ??
              widget.initial;
      await ref.read(photographerRepositoryProvider).updateMine(
            saved.copyWith(
              holidayMode: _mode,
              holidayDays: _picked.toList()..sort(),
            ),
          );
      ref
        ..invalidate(myPhotographerProfileProvider)
        ..invalidate(monthAvailabilityProvider);
    });
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final weekly = _mode == HolidayMode.weekly;
    final sorted = _picked.toList()..sort();
    final names = l10n.weekdaysShort.split(',');

    final String summary;
    if (sorted.isEmpty) {
      summary = l10n.holidaysNoneSummary;
    } else if (weekly) {
      summary = l10n.holidaysWeeklySummary(
        sorted.map((d) => names[d]).join(l10n.wordAnd),
      );
    } else {
      summary = l10n.holidaysMonthlySummary(sorted.join('، '));
    }

    final today = ref.watch(todayProvider);
    final month = DateTime(today.year, today.month);

    return ListView(
      padding: pageInsets(context),
      children: [
        SegmentedButton<HolidayMode>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: HolidayMode.weekly,
              label: Text(l10n.holidaysWeekly),
            ),
            ButtonSegment(
              value: HolidayMode.monthly,
              label: Text(l10n.holidaysMonthly),
            ),
          ],
          selected: {_mode},
          onSelectionChanged: (s) => setState(() => _mode = s.first),
        ),
        const VizoGap(VizoSpacing.md),
        Text(
          weekly ? l10n.holidaysWeeklyHint : l10n.holidaysMonthlyHint,
          style: TextStyle(fontSize: 14, color: muted),
        ),
        const VizoGap(VizoSpacing.md),
        if (weekly)
          Row(
            children: [
              for (var d = 0; d < 7; d++)
                Expanded(
                  child: _DayToggle(
                    label: names[d],
                    short: names[d].substring(0, 1),
                    selected: _picked.contains(d),
                    onTap: () => _toggle(d),
                  ),
                ),
            ],
          )
        else
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            children: [
              for (var d = 1; d <= 31; d++)
                _DateToggle(
                  day: d,
                  selected: _picked.contains(d),
                  onTap: () => _toggle(d),
                ),
            ],
          ),
        const VizoGap(VizoSpacing.md),
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.brightness == Brightness.dark
                ? Colors.white.withValues(alpha: 0.05)
                : VizoColors.cream,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.all(VizoSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline,
                  size: 18,
                  color: ToneColors.orange,
                ),
                const VizoGap(VizoSpacing.xs),
                Expanded(
                  child: Text(
                    summary,
                    style: const TextStyle(fontSize: 13, height: 1.7),
                  ),
                ),
              ],
            ),
          ),
        ),
        const VizoGap(VizoSpacing.md),
        Text(
          l10n.previewMonth(
            '${monthName(l10n, month.month)} ${month.year}',
          ),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: muted,
          ),
        ),
        const VizoGap(VizoSpacing.xs),
        _MonthPreview(month: month, profile: _preview),
        const VizoGap(VizoSpacing.lg),
        SaveButton(busy: _busy, onPressed: _save),
      ],
    );
  }
}

class _DayToggle extends StatelessWidget {
  const _DayToggle({
    required this.label,
    required this.short,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String short;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 26,
        child: Column(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? VizoColors.charcoal : null,
                border:
                    selected ? null : Border.all(color: scheme.outlineVariant),
              ),
              child: selected
                  ? const Icon(
                      Icons.wb_sunny_outlined,
                      size: 18,
                      color: VizoColors.orange,
                    )
                  : Text(
                      short,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
            const VizoGap(6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: TextStyle(
                fontSize: 11,
                color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateToggle extends StatelessWidget {
  const _DateToggle({
    required this.day,
    required this.selected,
    required this.onTap,
  });

  final int day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? VizoColors.charcoal : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: selected
              ? BorderSide.none
              : BorderSide(color: scheme.outlineVariant),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Center(
            child: Text(
              '$day',
              style: TextStyle(
                fontSize: 14,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                color: selected ? Colors.white : scheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// This month with the chosen holidays struck through.
class _MonthPreview extends StatelessWidget {
  const _MonthPreview({required this.month, required this.profile});

  final DateTime month;
  final PhotographerProfile profile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final count = DateTime(month.year, month.month + 1, 0).day;
    final offset = DateTime(month.year, month.month).weekday % 7;

    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.4,
      mainAxisSpacing: 3,
      crossAxisSpacing: 3,
      children: [
        for (final w in l10n.weekdaysShort.split(','))
          Center(
            child: Text(
              w,
              maxLines: 1,
              style: TextStyle(fontSize: 10.5, color: scheme.onSurfaceVariant),
            ),
          ),
        for (var i = 0; i < offset; i++) const SizedBox.shrink(),
        for (var d = 1; d <= count; d++)
          Builder(builder: (context) {
            final off = profile.isHoliday(DateTime(month.year, month.month, d));
            return Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: off ? scheme.onSurface.withValues(alpha: 0.06) : null,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$d',
                style: TextStyle(
                  fontSize: 12,
                  color: off ? scheme.onSurfaceVariant : scheme.onSurface,
                  decoration: off ? TextDecoration.lineThrough : null,
                ),
              ),
            );
          }),
      ],
    );
  }
}
