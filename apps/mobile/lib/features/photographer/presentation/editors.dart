import 'package:flutter/services.dart';
import '../../../core/layout.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../core/widgets/plain_rows.dart';
import '../../../l10n/app_localizations.dart';
import '../../availability/application/availability_providers.dart';
import '../../catalog/data/categories_repository.dart';
import '../../catalog/data/emirates_repository.dart';
import '../../catalog/presentation/category_icon.dart';
import '../application/photographer_providers.dart';
import 'formatting.dart';

// -----------------------------------------------------------------------------
// Shared pieces
// -----------------------------------------------------------------------------

/// Shows [builder] once [value] has data, with loading and error states.
Widget whenLoaded<T>(
  BuildContext context,
  AsyncValue<T> value,
  Widget Function(T data) builder,
) {
  return value.when(
    data: builder,
    loading: () => const Center(child: CircularProgressIndicator()),
    error: (_, _) => VizoEmptyState(
      icon: Icons.cloud_off_outlined,
      title: AppLocalizations.of(context).errorGeneric,
    ),
  );
}

class SaveButton extends StatelessWidget {
  const SaveButton({required this.busy, required this.onPressed, super.key});

  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: busy ? null : onPressed,
      child: busy
          ? const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : Text(AppLocalizations.of(context).save),
    );
  }
}

/// Runs [action], then shows "Saved" and goes back; shows an error otherwise.
Future<void> saveAndClose(
  BuildContext context,
  Future<void> Function() action,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.saved)));
    if (context.mounted) context.pop();
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
  }
}


// -----------------------------------------------------------------------------
// Professional profile
// -----------------------------------------------------------------------------

class ProProfilePage extends ConsumerWidget {
  const ProProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.sectionProProfile)),
      body: whenLoaded(
        context,
        ref.watch(myPhotographerProfileProvider),
        (profile) => profile == null
            ? const SizedBox.shrink()
            : _ProProfileForm(profile: profile),
      ),
    );
  }
}

final _instagramPattern = RegExp(r'^[A-Za-z0-9._]{1,30}$');

class _ProProfileForm extends ConsumerStatefulWidget {
  const _ProProfileForm({required this.profile});

  final PhotographerProfile profile;

  @override
  ConsumerState<_ProProfileForm> createState() => _ProProfileFormState();
}

class _ProProfileFormState extends ConsumerState<_ProProfileForm> {
  late final _name = TextEditingController(text: widget.profile.displayName);
  late final _bio = TextEditingController(text: widget.profile.bio ?? '');
  late final _years = TextEditingController(
    text: widget.profile.yearsExperience?.toString() ?? '',
  );
  late final _instagram =
      TextEditingController(text: widget.profile.instagram ?? '');
  late String? _emirate = widget.profile.baseEmirate;
  bool _busy = false;
  String? _nameError;
  String? _yearsError;
  String? _instagramError;

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _years.dispose();
    _instagram.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final years = _years.text.trim().isEmpty ? null : int.tryParse(_years.text);
    final instagram = _instagram.text.trim().replaceFirst('@', '');
    setState(() {
      _nameError = _name.text.trim().length < 2 ? l10n.errorNameRequired : null;
      _yearsError = _years.text.trim().isNotEmpty &&
              (years == null || years < 0 || years > 60)
          ? l10n.errorExperience
          : null;
      _instagramError =
          instagram.isNotEmpty && !_instagramPattern.hasMatch(instagram)
              ? l10n.errorInstagram
              : null;
    });
    if (_nameError != null || _yearsError != null || _instagramError != null) {
      return;
    }

    setState(() => _busy = true);
    final updated = PhotographerProfile(
      id: widget.profile.id,
      displayName: _name.text.trim(),
      bio: _bio.text,
      baseEmirate: _emirate,
      yearsExperience: years,
      instagram: instagram,
      avatarPath: widget.profile.avatarPath,
      bookingMode: widget.profile.bookingMode,
      responseWindowHours: widget.profile.responseWindowHours,
      minNoticeHours: widget.profile.minNoticeHours,
      maxAdvanceDays: widget.profile.maxAdvanceDays,
      bufferMinutes: widget.profile.bufferMinutes,
      isPublished: widget.profile.isPublished,
      verification: widget.profile.verification,
      ratingAvg: widget.profile.ratingAvg,
      ratingCount: widget.profile.ratingCount,
    );
    await saveAndClose(context, () async {
      await ref.read(photographerRepositoryProvider).updateMine(updated);
      ref.invalidate(myPhotographerProfileProvider);
    });
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final emirates = ref.watch(emiratesProvider).value ?? const [];

    return ListView(
      padding: pageInsets(context),
      children: [
        TextField(
          controller: _name,
          decoration: InputDecoration(
            labelText: l10n.displayNameLabel,
            errorText: _nameError,
          ),
        ),
        const VizoGap(VizoSpacing.md),
        TextField(
          controller: _bio,
          minLines: 3,
          maxLines: 6,
          maxLength: 1000,
          decoration: InputDecoration(
            labelText: l10n.bioLabel,
            alignLabelWithHint: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(VizoRadii.md),
            ),
          ),
        ),
        const VizoGap(VizoSpacing.md),
        if (emirates.isEmpty)
          const LinearProgressIndicator()
        else
        DropdownButtonFormField<String>(
          initialValue: _emirate,
          decoration: InputDecoration(labelText: l10n.baseEmirateLabel),
          items: [
            for (final e in emirates)
              DropdownMenuItem(
                value: e.code,
                child: Text(e.name.resolve(languageCode)),
              ),
          ],
          onChanged: (value) => setState(() => _emirate = value),
        ),
        const VizoGap(VizoSpacing.md),
        TextField(
          controller: _years,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: l10n.experienceLabel,
            errorText: _yearsError,
          ),
        ),
        const VizoGap(VizoSpacing.md),
        TextField(
          controller: _instagram,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(
            labelText: l10n.instagramLabel,
            prefixText: '@',
            errorText: _instagramError,
          ),
        ),
        const VizoGap(VizoSpacing.xl),
        SaveButton(busy: _busy, onPressed: _save),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Categories
// -----------------------------------------------------------------------------

class MyCategoriesPage extends ConsumerWidget {
  const MyCategoriesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.sectionCategories)),
      body: whenLoaded(
        context,
        ref.watch(myCategoryIdsProvider),
        (selected) => _CategoriesForm(initial: selected),
      ),
    );
  }
}

class _CategoriesForm extends ConsumerStatefulWidget {
  const _CategoriesForm({required this.initial});

  final Set<int> initial;

  @override
  ConsumerState<_CategoriesForm> createState() => _CategoriesFormState();
}

class _CategoriesFormState extends ConsumerState<_CategoriesForm> {
  late final Set<int> _selected = {...widget.initial};
  bool _busy = false;

  Future<void> _save() async {
    setState(() => _busy = true);
    await saveAndClose(context, () async {
      await ref.read(photographerRepositoryProvider).setMyCategories(_selected);
      ref.invalidate(myCategoryIdsProvider);
    });
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final categories = ref.watch(categoriesProvider).value ?? const [];

    return ListView(
      padding: pageInsets(context),
      children: [
        Text(l10n.categoriesHelp),
        const VizoGap(VizoSpacing.md),
        Wrap(
          spacing: VizoSpacing.xs,
          runSpacing: VizoSpacing.xs,
          children: [
            for (final c in categories)
              FilterChip(
                avatar: CategoryIcon(c.icon, size: 18),
                label: Text(c.name.resolve(languageCode)),
                selected: _selected.contains(c.id),
                showCheckmark: false,
                onSelected: (on) => setState(
                  () => on ? _selected.add(c.id) : _selected.remove(c.id),
                ),
              ),
          ],
        ),
        const VizoGap(VizoSpacing.xl),
        SaveButton(busy: _busy, onPressed: _save),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Service areas
// -----------------------------------------------------------------------------

class ServiceAreasPage extends ConsumerWidget {
  const ServiceAreasPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.sectionAreas)),
      body: whenLoaded(
        context,
        ref.watch(myServiceAreasProvider),
        (areas) => _AreasForm(initial: areas),
      ),
    );
  }
}

class _AreasForm extends ConsumerStatefulWidget {
  const _AreasForm({required this.initial});

  final List<ServiceArea> initial;

  @override
  ConsumerState<_AreasForm> createState() => _AreasFormState();
}

class _AreasFormState extends ConsumerState<_AreasForm> {
  late final Map<String, TextEditingController> _fees = {
    for (final a in widget.initial)
      a.emirateCode: TextEditingController(
        text: a.travelFeeFils == 0 ? '' : formatFilsAsAed(a.travelFeeFils),
      ),
  };
  final _errors = <String>{};
  bool _busy = false;

  @override
  void dispose() {
    for (final c in _fees.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final areas = <ServiceArea>[];
    _errors.clear();
    for (final entry in _fees.entries) {
      final text = entry.value.text.trim();
      final fils = text.isEmpty ? 0 : parseAedToFils(text);
      if (fils == null || fils > 10000000) {
        _errors.add(entry.key);
      } else {
        areas.add(ServiceArea(emirateCode: entry.key, travelFeeFils: fils));
      }
    }
    setState(() {});
    if (_errors.isNotEmpty) return;

    setState(() => _busy = true);
    await saveAndClose(context, () async {
      await ref.read(photographerRepositoryProvider).setMyServiceAreas(areas);
      ref.invalidate(myServiceAreasProvider);
    });
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final emirates = ref.watch(emiratesProvider).value ?? const [];

    return ListView(
      padding: pageInsets(context),
      children: [
        Text(l10n.areasHelp),
        const VizoGap(VizoSpacing.md),
        for (final e in emirates) ...[
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(e.name.resolve(languageCode)),
            value: _fees.containsKey(e.code),
            onChanged: (on) => setState(() {
              if (on ?? false) {
                _fees[e.code] = TextEditingController();
              } else {
                _fees.remove(e.code)?.dispose();
                _errors.remove(e.code);
              }
            }),
          ),
          if (_fees.containsKey(e.code))
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: VizoSpacing.xxl,
                bottom: VizoSpacing.sm,
              ),
              child: TextField(
                controller: _fees[e.code],
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: l10n.travelFeeLabel,
                  hintText: l10n.travelFeeHint,
                  errorText: _errors.contains(e.code) ? l10n.errorAmount : null,
                ),
              ),
            ),
        ],
        const VizoGap(VizoSpacing.lg),
        SaveButton(busy: _busy, onPressed: _save),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Booking settings
// -----------------------------------------------------------------------------

/// Advanced booking settings (design K1): one row per setting with its
/// current value; tapping a row opens a sheet to choose. Booking mode lives
/// on the main booking settings page.
class BookingSettingsPage extends ConsumerWidget {
  const BookingSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.advancedSettings)),
      body: whenLoaded(
        context,
        ref.watch(myPhotographerProfileProvider),
        (profile) => profile == null
            ? const SizedBox.shrink()
            : _BookingForm(initial: profile),
      ),
    );
  }
}

class _BookingForm extends ConsumerStatefulWidget {
  const _BookingForm({required this.initial});

  final PhotographerProfile initial;

  @override
  ConsumerState<_BookingForm> createState() => _BookingFormState();
}

class _BookingFormState extends ConsumerState<_BookingForm> {
  late PhotographerProfile _p = widget.initial;
  bool _busy = false;

  Future<void> _save() async {
    setState(() => _busy = true);
    await saveAndClose(context, () async {
      // Holidays are saved on their own page; start from the saved profile.
      final saved =
          await ref.read(myPhotographerProfileProvider.future) ?? _p;
      await ref.read(photographerRepositoryProvider).updateMine(
            saved.copyWith(
              responseWindowHours: _p.responseWindowHours,
              minNoticeHours: _p.minNoticeHours,
              maxAdvanceDays: _p.maxAdvanceDays,
              bufferMinutes: _p.bufferMinutes,
            ),
          );
      ref
        ..invalidate(myPhotographerProfileProvider)
        ..invalidate(monthAvailabilityProvider);
    });
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _choose({
    required String title,
    required String help,
    required List<int> options,
    required int selected,
    required String Function(int) label,
    required ValueChanged<int> onChosen,
  }) async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) =>
          _ChoiceSheet(
            title: title,
            help: help,
            options: options,
            selected: selected,
            label: label,
          ),
    );
    if (picked != null) setState(() => onChosen(picked));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final saved = ref.watch(myPhotographerProfileProvider).value ?? _p;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsetsDirectional.only(
              bottom: bottomClearance(context),
            ),
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  VizoSpacing.lg,
                  0,
                  VizoSpacing.lg,
                  VizoSpacing.xs,
                ),
                child: Text(
                  l10n.advancedIntro,
                  style: TextStyle(fontSize: 13, color: muted),
                ),
              ),
              if (_p.bookingMode == BookingMode.request) ...[
                PlainSectionTitle(l10n.sectionRequests),
                PlainRow(
                  icon: Icons.schedule_outlined,
                  label: l10n.responseWindowLabel,
                  subtitle: l10n.responseWindowSub,
                  value: l10n.hoursCount(_p.responseWindowHours),
                  onTap: () => _choose(
                    title: l10n.responseWindowLabel,
                    help: l10n.responseSheetHelp,
                    options: PhotographerOptions.responseWindowHours,
                    selected: _p.responseWindowHours,
                    label: (h) => l10n.hoursCount(h),
                    onChosen: (h) =>
                        _p = _p.copyWith(responseWindowHours: h),
                  ),
                ),
              ],
              PlainSectionTitle(l10n.sectionTimes),
              PlainRow(
                icon: Icons.hourglass_empty_rounded,
                label: l10n.minNoticeLabel,
                subtitle: l10n.minNoticeSub,
                value: formatNoticeHours(l10n, _p.minNoticeHours),
                onTap: () => _choose(
                  title: l10n.minNoticeLabel,
                  help: l10n.minNoticeSheetHelp,
                  options: PhotographerOptions.minNoticeHours,
                  selected: _p.minNoticeHours,
                  label: (h) => formatNoticeHours(l10n, h),
                  onChosen: (h) => _p = _p.copyWith(minNoticeHours: h),
                ),
              ),
              const PlainDivider(),
              PlainRow(
                icon: Icons.date_range_outlined,
                label: l10n.maxAdvanceLabel,
                value: formatAdvanceDays(l10n, _p.maxAdvanceDays),
                onTap: () => _choose(
                  title: l10n.maxAdvanceLabel,
                  help: l10n.maxAdvanceSheetHelp,
                  options: PhotographerOptions.maxAdvanceDays,
                  selected: _p.maxAdvanceDays,
                  label: (d) => formatAdvanceDays(l10n, d),
                  onChosen: (d) => _p = _p.copyWith(maxAdvanceDays: d),
                ),
              ),
              const PlainDivider(),
              PlainRow(
                icon: Icons.pause_circle_outline,
                label: l10n.bufferLabel,
                value: formatMinutes(l10n, _p.bufferMinutes),
                onTap: () => _choose(
                  title: l10n.bufferLabel,
                  help: l10n.bufferSheetHelp,
                  options: PhotographerOptions.bufferMinutes,
                  selected: _p.bufferMinutes,
                  label: (m) => formatMinutes(l10n, m),
                  onChosen: (m) => _p = _p.copyWith(bufferMinutes: m),
                ),
              ),
              PlainSectionTitle(l10n.sectionHolidays),
              PlainRow(
                icon: Icons.wb_sunny_outlined,
                label: l10n.recurringHolidays,
                subtitle: l10n.recurringHolidaysSub,
                value: holidaysValue(l10n, saved),
                onTap: () => context.go(AppRoutes.dashboardHolidays),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            VizoSpacing.lg,
            VizoSpacing.sm,
            VizoSpacing.lg,
            bottomClearance(context, extra: VizoSpacing.md),
          ),
          child: SaveButton(busy: _busy, onPressed: _save),
        ),
      ],
    );
  }
}

/// "كل جمعة وسبت", "كل شهر: 1، 15" or "لا توجد".
String holidaysValue(AppLocalizations l10n, PhotographerProfile p) {
  if (p.holidayDays.isEmpty) return l10n.holidaysNone;
  if (p.holidayMode == HolidayMode.weekly) {
    final names = l10n.weekdaysShort.split(',');
    return l10n.holidaysEveryWeek(
      p.holidayDays.map((d) => names[d]).join(l10n.wordAnd),
    );
  }
  return l10n.holidaysEveryMonth(p.holidayDays.join('، '));
}

class _ChoiceSheet extends StatelessWidget {
  const _ChoiceSheet({
    required this.title,
    required this.help,
    required this.options,
    required this.selected,
    required this.label,
  });

  final String title;
  final String help;
  final List<int> options;
  final int selected;
  final String Function(int) label;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          VizoSpacing.lg,
          0,
          VizoSpacing.lg,
          VizoSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
            const VizoGap(VizoSpacing.xxs),
            Text(
              help,
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
            const VizoGap(VizoSpacing.sm),
            for (final o in options)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  o == selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: o == selected ? scheme.onSurface : null,
                ),
                title: Text(label(o)),
                onTap: () => Navigator.of(context).pop(o),
              ),
            const VizoGap(VizoSpacing.sm),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.done),
            ),
          ],
        ),
      ),
    );
  }
}
