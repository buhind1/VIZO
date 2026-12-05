import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../core/layout.dart';
import '../../../l10n/app_localizations.dart';
import '../../availability/application/availability_providers.dart';
import '../../catalog/data/categories_repository.dart';
import '../application/photographer_providers.dart';
import 'editors.dart';

const _cream = VizoColors.cream;
const _maxTeam = 50;

/// Booking settings (design G2): specialty, working alone or with a team,
/// team size, and instant confirmation.
class BookingSetupPage extends ConsumerWidget {
  const BookingSetupPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.sectionBooking)),
      body: whenLoaded(
        context,
        ref.watch(myPhotographerProfileProvider),
        (profile) => profile == null
            ? const SizedBox.shrink()
            : _SetupForm(initial: profile),
      ),
    );
  }
}

class _SetupForm extends ConsumerStatefulWidget {
  const _SetupForm({required this.initial});

  final PhotographerProfile initial;

  @override
  ConsumerState<_SetupForm> createState() => _SetupFormState();
}

class _SetupFormState extends ConsumerState<_SetupForm> {
  late PhotographerProfile _p = widget.initial;
  bool _busy = false;

  bool get _team => _p.teamSize > 1;

  Future<void> _save() async {
    setState(() => _busy = true);
    await saveAndClose(context, () async {
      // Advanced settings and holidays save on their own pages; start from
      // the saved profile and apply this page's choices.
      final saved =
          await ref.read(myPhotographerProfileProvider.future) ?? _p;
      await ref.read(photographerRepositoryProvider).updateMine(
            saved.copyWith(
              teamSize: _p.teamSize,
              specialtyCategoryId: _p.specialtyCategoryId,
              bookingMode: _p.bookingMode,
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
    final lang = Localizations.localeOf(context).languageCode;

    final categories = ref.watch(categoriesProvider).value ?? const [];

    return ListView(
      padding: pageInsets(context, all: VizoSpacing.md),
      children: [
        _Card(
          title: l10n.specialtyTitle,
          subtitle: l10n.specialtyHelp,
          child: Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final c in categories)
                _SpecialtyChip(
                  label: c.name.resolve(lang),
                  selected: _p.specialtyCategoryId == c.id,
                  onTap: () => setState(() => _p = _p.copyWith(
                        specialtyCategoryId:
                            _p.specialtyCategoryId == c.id ? null : c.id,
                      )),
                ),
            ],
          ),
        ),
        _Card(
          title: l10n.workModeTitle,
          child: Row(
            children: [
              Expanded(
                child: _ModeTile(
                  icon: Icons.person_outline,
                  title: l10n.workSoloTitle,
                  body: l10n.workSoloBody,
                  selected: !_team,
                  onTap: () =>
                      setState(() => _p = _p.copyWith(teamSize: 1)),
                ),
              ),
              const VizoGap(VizoSpacing.sm),
              Expanded(
                child: _ModeTile(
                  icon: Icons.groups_outlined,
                  title: l10n.workTeamTitle,
                  body: l10n.workTeamBody,
                  selected: _team,
                  onTap: () => setState(() {
                    if (!_team) _p = _p.copyWith(teamSize: 2);
                  }),
                ),
              ),
            ],
          ),
        ),
        if (_team)
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.teamSizeTitle,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _Stepper(
                      value: _p.teamSize,
                      min: 2,
                      max: _maxTeam,
                      onChanged: (v) =>
                          setState(() => _p = _p.copyWith(teamSize: v)),
                    ),
                  ],
                ),
                const VizoGap(VizoSpacing.sm),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white.withValues(alpha: 0.05)
                        : _cream,
                    borderRadius: BorderRadius.circular(VizoRadii.md),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(VizoSpacing.sm),
                    child: Row(
                      children: [
                        for (var i = 0; i < _p.teamSize.clamp(0, 3); i++)
                          Padding(
                            padding:
                                const EdgeInsetsDirectional.only(end: 4),
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFFFFE7D6),
                              ),
                              child: const Icon(
                                Icons.photo_camera_outlined,
                                size: 17,
                                color: Color(0xFFB85A12),
                              ),
                            ),
                          ),
                        const VizoGap(VizoSpacing.xs),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.teamRule,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                l10n.bookingsPerDay(_p.teamSize),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        _Card(
          child: Row(
            children: [
              const Icon(Icons.bolt_outlined),
              const VizoGap(VizoSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.instantConfirmTitle,
                      style: const TextStyle(fontSize: 15),
                    ),
                    Text(
                      l10n.instantConfirmBody,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _p.bookingMode == BookingMode.instant,
                onChanged: (on) => setState(() => _p = _p.copyWith(
                      bookingMode: on ? BookingMode.instant : BookingMode.request,
                    )),
              ),
            ],
          ),
        ),
        _Card(
          padding: EdgeInsets.zero,
          child: ListTile(
            leading: const Icon(Icons.tune_rounded),
            title: Text(l10n.advancedSettings),
            subtitle: Text(l10n.advancedSettingsBody),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go(AppRoutes.dashboardBookingAdvanced),
          ),
        ),
        const VizoGap(VizoSpacing.md),
        SaveButton(busy: _busy, onPressed: _save),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.child,
    this.title,
    this.subtitle,
    this.padding = const EdgeInsets.all(VizoSpacing.md),
  });

  final String? title;
  final String? subtitle;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: VizoSpacing.sm),
      child: Container(
        padding: padding,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null)
              Text(
                title!,
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            if (subtitle != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 2),
                child: Text(
                  subtitle!,
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
              ),
            if (title != null) const VizoGap(VizoSpacing.sm),
            child,
          ],
        ),
      ),
    );
  }
}

class _SpecialtyChip extends StatelessWidget {
  const _SpecialtyChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? VizoColors.charcoal : Colors.transparent,
        shape: StadiumBorder(
          side: selected
              ? BorderSide.none
              : BorderSide(color: scheme.outlineVariant),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected) ...[
                  const Icon(Icons.star_rounded,
                      size: 15, color: VizoColors.orange),
                  const VizoGap(4),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: selected ? Colors.white : scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.icon,
    required this.title,
    required this.body,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected
            ? VizoColors.orange.withValues(alpha: 0.08)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? VizoColors.orange : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: VizoSpacing.md,
                  horizontal: VizoSpacing.xs,
                ),
                child: Column(
                  children: [
                    Icon(icon, size: 30),
                    const VizoGap(6),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      body,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                const PositionedDirectional(
                  top: 8,
                  end: 8,
                  child: CircleAvatar(
                    radius: 10,
                    backgroundColor: VizoColors.orange,
                    child: Icon(Icons.check, size: 13, color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final style = IconButton.styleFrom(
      fixedSize: const Size.square(44),
      side: BorderSide(color: scheme.outlineVariant),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: l10n.decrease,
          style: style,
          onPressed: value > min ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove),
        ),
        SizedBox(
          width: 52,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          tooltip: l10n.increase,
          style: style,
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}
