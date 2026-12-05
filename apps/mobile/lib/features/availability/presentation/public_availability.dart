import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../application/availability_providers.dart';
import 'availability_calendar.dart';

/// The calendar on a photographer's public page. Clients see how many
/// photographers are free each day; closed and full days look the same.
class PublicAvailability extends ConsumerStatefulWidget {
  const PublicAvailability({required this.profile, super.key});

  final PhotographerProfile profile;

  @override
  ConsumerState<PublicAvailability> createState() => _PublicAvailabilityState();
}

class _PublicAvailabilityState extends ConsumerState<PublicAvailability> {
  late final DateTime _today = ref.read(todayProvider);
  late DateTime _month = DateTime(_today.year, _today.month);
  DateTime? _selected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final key = (widget.profile.id, _month);
    final daysAsync = ref.watch(monthAvailabilityProvider(key));
    final days = daysAsync.value ?? const <DateTime, DayAvailability>{};
    final canGoBack = _month.isAfter(DateTime(_today.year, _today.month));
    final alone = widget.profile.worksAlone;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MonthHeader(
          month: _month,
          onPrevious: canGoBack
              ? () => setState(
                    () => _month = DateTime(_month.year, _month.month - 1),
                  )
              : null,
          onNext: () => setState(
            () => _month = DateTime(_month.year, _month.month + 1),
          ),
        ),
        const VizoGap(VizoSpacing.sm),
        if (daysAsync.isLoading && days.isEmpty)
          const Padding(
            padding: EdgeInsets.all(VizoSpacing.lg),
            child: Center(child: CircularProgressIndicator()),
          )
        else
          AvailabilityGrid(
            month: _month,
            days: days,
            today: _today,
            style: CalendarStyle.client,
            selected: _selected,
            onSelect: (d) => setState(() => _selected = d),
          ),
        ColorKeyLine(
          text: l10n.clientKeyLine,
          entries: [
            if (alone)
              (toneDot(DayTone.allFree), l10n.keySoloFree)
            else ...[
              (toneDot(DayTone.allFree), l10n.keyAllFree),
              (toneDot(DayTone.some), l10n.keyLimited),
              (toneDot(DayTone.last), l10n.keyLast),
            ],
            (
              const Text(
                '20',
                style: TextStyle(
                  fontSize: 12,
                  color: ToneColors.muted,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
              l10n.keyUnavailable,
            ),
          ],
        ),
      ],
    );
  }
}
