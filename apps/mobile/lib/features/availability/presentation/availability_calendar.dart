import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../l10n/app_localizations.dart';

/// Colours of the approved calendar (design H4 with coloured numbers).
abstract final class ToneColors {
  static const green = Color(0xFF2E7D5B);
  static const greenBg = Color(0xFFE4F2EA);
  static const orange = Color(0xFFB85A12);
  static const orangeBg = Color(0xFFFFE7D6);
  static const red = Color(0xFFB3261E);
  static const redBg = Color(0xFFFBE3E1);
  static const muted = Color(0xFFB5B0A8);

  static (Color fg, Color bg) of(DayTone tone) => switch (tone) {
        DayTone.allFree => (green, greenBg),
        DayTone.some => (orange, orangeBg),
        DayTone.last => (red, redBg),
        _ => (muted, Colors.transparent),
      };
}

String monthName(AppLocalizations l10n, int month) =>
    l10n.monthNames.split(',')[month - 1];

/// "الأحد 20 ديسمبر".
String longDate(AppLocalizations l10n, DateTime d) =>
    '${l10n.weekdaysLong.split(',')[d.weekday % 7]} ${d.day} ${monthName(l10n, d.month)}';

/// Month title with previous / next buttons and an optional [trailing].
class MonthHeader extends StatelessWidget {
  const MonthHeader({
    required this.month,
    required this.onPrevious,
    required this.onNext,
    this.trailing,
    super.key,
  });

  final DateTime month;
  final VoidCallback? onPrevious;
  final VoidCallback onNext;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        RoundIconButton(
          icon: Icons.chevron_left,
          tooltip: l10n.prevMonth,
          onPressed: onPrevious,
        ),
        Expanded(
          child: Text(
            '${monthName(l10n, month.month)} ${month.year}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ),
        RoundIconButton(
          icon: Icons.chevron_right,
          tooltip: l10n.nextMonth,
          onPressed: onNext,
        ),
        if (trailing != null) ...[const VizoGap(VizoSpacing.xs), trailing!],
      ],
    );
  }
}

/// A 36 px outlined circular icon button (44 px touch area).
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      style: IconButton.styleFrom(
        fixedSize: const Size.square(40),
        side: BorderSide(color: scheme.outlineVariant),
        backgroundColor: scheme.surface,
      ),
    );
  }
}

enum CalendarStyle { owner, client }

/// A month of days, Sunday first. Each day shows the number of free
/// photographers in a colour (see [ToneColors]).
class AvailabilityGrid extends StatelessWidget {
  const AvailabilityGrid({
    required this.month,
    required this.days,
    required this.today,
    required this.style,
    this.selected,
    this.onSelect,
    super.key,
  });

  final DateTime month;
  final Map<DateTime, DayAvailability> days;
  final DateTime today;
  final CalendarStyle style;
  final DateTime? selected;
  final ValueChanged<DateTime>? onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final first = DateTime(month.year, month.month);
    final count = DateTime(month.year, month.month + 1, 0).day;
    final offset = first.weekday % 7;
    final rows = ((offset + count) / 7).ceil();
    final gap = style == CalendarStyle.owner ? 4.0 : 0.0;

    Widget cell(int index) {
      final dayNumber = index - offset + 1;
      if (dayNumber < 1 || dayNumber > count) return const SizedBox.shrink();
      final date = DateTime(month.year, month.month, dayNumber);
      final info = days[date];
      final tone = info == null
          ? (date.isBefore(today) ? DayTone.past : DayTone.full)
          : dayTone(info, today);
      final isSelected = selected == date;
      final tap = tone == DayTone.past || onSelect == null
          ? null
          : () => onSelect!(date);
      return style == CalendarStyle.owner
          ? _OwnerDay(
              date: date,
              tone: tone,
              available: info?.available ?? 0,
              selected: isSelected,
              isToday: date == today,
              onTap: tap,
            )
          : _ClientDay(
              date: date,
              tone: tone,
              available: info?.available ?? 0,
              selected: isSelected,
              onTap: tone == DayTone.full ? null : tap,
            );
    }

    return Column(
      children: [
        Row(
          children: [
            for (final w in l10n.weekdaysShort.split(','))
              Expanded(
                child: Text(
                  w,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
                ),
              ),
          ],
        ),
        const VizoGap(VizoSpacing.xs),
        for (var r = 0; r < rows; r++)
          Padding(
            padding: EdgeInsetsDirectional.only(bottom: gap),
            child: Row(
              children: [
                for (var c = 0; c < 7; c++) ...[
                  if (c > 0) SizedBox(width: gap),
                  Expanded(child: cell(r * 7 + c)),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _OwnerDay extends StatelessWidget {
  const _OwnerDay({
    required this.date,
    required this.tone,
    required this.available,
    required this.selected,
    required this.isToday,
    required this.onTap,
  });

  final DateTime date;
  final DayTone tone;
  final int available;
  final bool selected;
  final bool isToday;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (fg, bg) = ToneColors.of(tone);

    final Color fill = switch (tone) {
      DayTone.full => VizoColors.charcoal,
      DayTone.closed ||
      DayTone.holiday =>
        scheme.onSurface.withValues(alpha: 0.06),
      _ => Colors.transparent,
    };
    final Color dateColor = switch (tone) {
      DayTone.past => ToneColors.muted,
      DayTone.full => Colors.white,
      DayTone.closed || DayTone.holiday => scheme.onSurfaceVariant,
      _ => scheme.onSurface,
    };
    final Widget mark = switch (tone) {
      DayTone.past => const SizedBox(height: 20),
      DayTone.full =>
        const Icon(Icons.close_rounded, size: 16, color: VizoColors.orange),
      DayTone.closed =>
        Icon(Icons.lock_outline, size: 15, color: scheme.onSurfaceVariant),
      DayTone.holiday =>
        Icon(Icons.wb_sunny_outlined, size: 15, color: scheme.onSurfaceVariant),
      _ => Container(
          constraints: const BoxConstraints(minWidth: 24),
          height: 20,
          padding: const EdgeInsets.symmetric(horizontal: 5),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Text(
            '$available',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: fg,
              height: 1,
            ),
          ),
        ),
    };

    final border = selected
        ? Border.all(color: scheme.onSurface, width: 2)
        : tone == DayTone.past ||
                tone == DayTone.full ||
                tone == DayTone.closed ||
                tone == DayTone.holiday
            ? null
            : Border.all(color: scheme.outlineVariant);

    return Semantics(
      button: onTap != null,
      selected: selected,
      child: Material(
        color: fill,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            height: 60,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: border,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${date.day}',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1,
                    color: isToday ? ToneColors.orange : dateColor,
                    fontWeight: isToday || selected
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(height: 20, child: Center(child: mark)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ClientDay extends StatelessWidget {
  const _ClientDay({
    required this.date,
    required this.tone,
    required this.available,
    required this.selected,
    required this.onTap,
  });

  final DateTime date;
  final DayTone tone;
  final int available;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final unavailable = tone == DayTone.full ||
        tone == DayTone.closed ||
        tone == DayTone.holiday;
    final (fg, _) = ToneColors.of(tone);
    final showCount = !unavailable && tone != DayTone.past;

    return Semantics(
      button: onTap != null,
      selected: selected,
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: SizedBox(
          height: 56,
          child: Column(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? VizoColors.charcoal : null,
                ),
                child: Text(
                  '${date.day}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? Colors.white
                        : tone == DayTone.past || unavailable
                            ? ToneColors.muted
                            : scheme.onSurface,
                    decoration:
                        unavailable ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              SizedBox(
                height: 16,
                child: showCount
                    ? Text(
                        '$available',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: fg,
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A quiet line of text with a small (!) button. Tapping it shows the colour
/// key in a bubble.
class ColorKeyLine extends StatelessWidget {
  const ColorKeyLine({required this.text, required this.entries, super.key});

  final String text;
  final List<(Widget mark, String label)> entries;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    return MenuAnchor(
      alignmentOffset: const Offset(0, 6),
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(scheme.surface),
        elevation: const WidgetStatePropertyAll(6),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      menuChildren: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 220),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.colorsMeaning,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const VizoGap(VizoSpacing.sm),
                for (final (mark, label) in entries)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(bottom: 9),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(width: 26, child: Center(child: mark)),
                        const VizoGap(VizoSpacing.xs),
                        Text(label, style: const TextStyle(fontSize: 13)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
      builder: (context, controller, _) => InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () =>
            controller.isOpen ? controller.close() : controller.open(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            children: [
              Flexible(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const VizoGap(6),
              Semantics(
                label: l10n.colorsMeaning,
                button: true,
                child: Container(
                  width: 18,
                  height: 18,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: scheme.onSurfaceVariant,
                      width: 1.4,
                    ),
                  ),
                  child: Text(
                    '!',
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small coloured number, as in the calendar.
Widget toneNumber(int n, DayTone tone) {
  final (fg, bg) = ToneColors.of(tone);
  return Container(
    constraints: const BoxConstraints(minWidth: 24),
    height: 20,
    padding: const EdgeInsets.symmetric(horizontal: 5),
    alignment: Alignment.center,
    decoration:
        BoxDecoration(color: bg, borderRadius: BorderRadius.circular(7)),
    child: Text(
      '$n',
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: fg,
        height: 1,
      ),
    ),
  );
}

Widget toneDot(DayTone tone) => Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: ToneColors.of(tone).$1,
      ),
    );

Widget fullMark() => Container(
      width: 24,
      height: 20,
      decoration: BoxDecoration(
        color: VizoColors.charcoal,
        borderRadius: BorderRadius.circular(7),
      ),
      child: const Icon(Icons.close_rounded, size: 13, color: VizoColors.orange),
    );

Widget holidayMark(BuildContext context) => Container(
      width: 24,
      height: 20,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Icon(
        Icons.wb_sunny_outlined,
        size: 13,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );

Widget closedMark(BuildContext context) => Container(
      width: 24,
      height: 20,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Icon(
        Icons.lock_outline,
        size: 13,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
