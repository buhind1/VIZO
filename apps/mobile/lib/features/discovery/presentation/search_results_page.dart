import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../core/layout.dart';
import '../../../l10n/app_localizations.dart';
import '../../availability/application/availability_providers.dart';
import '../../availability/presentation/availability_calendar.dart';
import '../../catalog/data/categories_repository.dart';
import '../../catalog/data/emirates_repository.dart';
import '../application/discovery_providers.dart';
import 'discovery_widgets.dart';
import 'search_page.dart';

const _pageSize = 20;

String sortLabel(AppLocalizations l10n, SearchSort s) => switch (s) {
      SearchSort.best => l10n.sortBest,
      SearchSort.rating => l10n.sortRating,
      SearchSort.price => l10n.sortPrice,
      SearchSort.newest => l10n.sortNewest,
    };

/// Search results (design P1): what was searched at the top, the filter
/// button with the number of active filters, then photographers.
class SearchResultsPage extends ConsumerStatefulWidget {
  const SearchResultsPage({required this.request, super.key});

  final SearchRequest request;

  @override
  ConsumerState<SearchResultsPage> createState() => _SearchResultsPageState();
}

class _SearchResultsPageState extends ConsumerState<SearchResultsPage> {
  late SearchFilters _filters = widget.request.filters;
  final _items = <PhotographerSummary>[];
  bool _loading = false;
  bool _done = false;
  bool _failed = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _load();
    if (widget.request.openFilters) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _editFilters());
    }
  }

  Future<void> _load() async {
    if (_loading || _done) return;
    final generation = _generation;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final more = await ref
          .read(discoveryRepositoryProvider)
          .search(_filters, limit: _pageSize, offset: _items.length);
      if (!mounted || generation != _generation) return;
      setState(() {
        _items.addAll(more);
        _done = more.length < _pageSize;
      });
    } catch (_) {
      if (mounted && generation == _generation) setState(() => _failed = true);
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  void _apply(SearchFilters filters) {
    setState(() {
      _filters = filters;
      _items.clear();
      _done = false;
      _loading = false;
      _generation++;
    });
    _load();
  }

  Future<void> _editFilters() async {
    final result = await showModalBottomSheet<SearchFilters>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => FilterSheet(initial: _filters),
    );
    if (result != null && result != _filters) _apply(result);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final lang = Localizations.localeOf(context).languageCode;
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final emirates = ref.watch(emiratesProvider).value ?? const <Emirate>[];

    final title = [
      if (_filters.query.trim().isNotEmpty) _filters.query.trim(),
      for (final c in categories)
        if (c.id == _filters.categoryId) c.name.resolve(lang),
    ].join(' · ');
    final subtitle = [
      if (_filters.emirates.isEmpty)
        l10n.allEmirates
      else
        [
          for (final e in emirates)
            if (_filters.emirates.contains(e.code)) e.name.resolve(lang),
        ].join('، '),
      if (_filters.date case final d?) longDate(l10n, d) else l10n.anyDay,
    ].join(' · ');

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                VizoSpacing.sm,
                VizoSpacing.sm,
                VizoSpacing.md,
                0,
              ),
              child: Row(
                children: [
                  const BackButton(),
                  Expanded(
                    child: Material(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => context.pop(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title.isEmpty ? l10n.anyType : title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: muted),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const VizoGap(VizoSpacing.xs),
                  Badge(
                    isLabelVisible: _filters.activeCount > 0,
                    label: Text('${_filters.activeCount}'),
                    backgroundColor: VizoColors.orange,
                    textColor: VizoColors.charcoal,
                    child: IconButton(
                      tooltip: l10n.filtersTitle,
                      onPressed: _editFilters,
                      style: IconButton.styleFrom(
                        side: BorderSide(color: theme.colorScheme.outlineVariant),
                        fixedSize: const Size.square(44),
                      ),
                      icon: const Icon(Icons.tune_rounded),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                VizoSpacing.lg,
                VizoSpacing.sm,
                VizoSpacing.sm,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _items.isEmpty && _loading
                          ? ''
                          : l10n.resultsCount(_items.length),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  PopupMenuButton<SearchSort>(
                    tooltip: l10n.sortLabel,
                    initialValue: _filters.sort,
                    onSelected: (s) => _apply(_filters.copyWith(sort: s)),
                    itemBuilder: (_) => [
                      for (final s in SearchSort.values)
                        PopupMenuItem(value: s, child: Text(sortLabel(l10n, s))),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.all(VizoSpacing.xs),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.swap_vert_rounded, size: 18, color: muted),
                          const VizoGap(4),
                          Text(
                            '${l10n.sortLabel}: ',
                            style: TextStyle(fontSize: 13, color: muted),
                          ),
                          Text(
                            sortLabel(l10n, _filters.sort),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _results(l10n)),
          ],
        ),
      ),
    );
  }

  Widget _results(AppLocalizations l10n) {
    if (_items.isEmpty && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_items.isEmpty) {
      return VizoEmptyState(
        icon: _failed ? Icons.cloud_off_outlined : Icons.search_off_rounded,
        title: _failed ? l10n.errorGeneric : l10n.noResults,
        message: _failed ? null : l10n.noResultsBody,
        action: _failed
            ? OutlinedButton(onPressed: _load, child: Text(l10n.retry))
            : null,
      );
    }
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.extentAfter < 400) _load();
        return false;
      },
      child: ListView.separated(
        padding: EdgeInsetsDirectional.only(bottom: bottomClearance(context)),
        itemCount: _items.length + (_done ? 0 : 1),
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, i) => i == _items.length
            ? const Padding(
                padding: EdgeInsets.all(VizoSpacing.lg),
                child: Center(child: CircularProgressIndicator()),
              )
            : PhotographerResultCard(
                summary: _items[i],
                date: _filters.date,
              ),
      ),
    );
  }
}

/// The filters (order, type, date, emirates, price, instant confirmation).
class FilterSheet extends ConsumerStatefulWidget {
  const FilterSheet({required this.initial, super.key});

  final SearchFilters initial;

  @override
  ConsumerState<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<FilterSheet> {
  late SearchFilters _f = widget.initial;
  late final _min = TextEditingController(
    text: _aed(widget.initial.minPriceFils),
  );
  late final _max = TextEditingController(
    text: _aed(widget.initial.maxPriceFils),
  );

  static String _aed(int? fils) => fils == null ? '' : '${fils ~/ 100}';
  static int? _fils(String text) {
    final v = int.tryParse(text.trim());
    return v == null || v <= 0 ? null : v * 100;
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = ref.read(todayProvider);
    final picked = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      initialDate: _f.date ?? today,
    );
    if (picked != null) setState(() => _f = _f.copyWith(date: picked));
  }

  SearchFilters get _result => _f.copyWith(
        minPriceFils: _fils(_min.text),
        maxPriceFils: _fils(_max.text),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final lang = Localizations.localeOf(context).languageCode;
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final emirates = ref.watch(emiratesProvider).value ?? const <Emirate>[];

    Widget section(String title, Widget child) => Padding(
          padding: const EdgeInsetsDirectional.only(bottom: VizoSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const VizoGap(VizoSpacing.sm),
              child,
            ],
          ),
        );

    Widget chips<T>(
      Iterable<(T, String)> options,
      bool Function(T) isOn,
      void Function(T) onTap,
    ) =>
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (value, label) in options)
              ChoiceChip(
                label: Text(label),
                selected: isOn(value),
                showCheckmark: false,
                onSelected: (_) => setState(() => onTap(value)),
              ),
          ],
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(bottom: VizoSpacing.sm),
          child: Text(
            l10n.filtersTitle,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ),
        const Divider(height: 1),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(VizoSpacing.lg),
            children: [
              section(
                l10n.sortLabel,
                chips(
                  [for (final s in SearchSort.values) (s, sortLabel(l10n, s))],
                  (s) => _f.sort == s,
                  (s) => _f = _f.copyWith(sort: s),
                ),
              ),
              section(
                l10n.filterCategory,
                chips<int?>(
                  [
                    (null, l10n.anyType),
                    for (final c in categories) (c.id, c.name.resolve(lang)),
                  ],
                  (id) => _f.categoryId == id,
                  (id) => _f = _f.copyWith(categoryId: id),
                ),
              ),
              section(
                l10n.filterDate,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Material(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: theme.colorScheme.outlineVariant),
                      ),
                      child: ListTile(
                        leading: const Icon(Icons.calendar_month_outlined),
                        title: Text(
                          _f.date == null
                              ? l10n.chooseDate
                              : longDate(l10n, _f.date!),
                        ),
                        trailing: _f.date == null
                            ? null
                            : IconButton(
                                tooltip: l10n.clearAll,
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () => setState(
                                  () => _f = _f.copyWith(date: null),
                                ),
                              ),
                        onTap: _pickDate,
                      ),
                    ),
                    if (_f.date != null)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(top: 6),
                        child: Text(
                          l10n.dateFilterNote,
                          style: TextStyle(fontSize: 12.5, color: muted),
                        ),
                      ),
                  ],
                ),
              ),
              section(
                l10n.filterEmirates,
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final e in emirates)
                      FilterChip(
                        label: Text(e.name.resolve(lang)),
                        selected: _f.emirates.contains(e.code),
                        showCheckmark: false,
                        onSelected: (on) => setState(() {
                          final set = {..._f.emirates};
                          if (on) {
                            set.add(e.code);
                          } else {
                            set.remove(e.code);
                          }
                          _f = _f.copyWith(emirates: set);
                        }),
                      ),
                  ],
                ),
              ),
              section(
                l10n.filterPrice,
                Row(
                  children: [
                    for (final (label, controller) in [
                      (l10n.priceFrom, _min),
                      (l10n.priceTo, _max),
                    ]) ...[
                      if (controller == _max) const VizoGap(VizoSpacing.sm),
                      Expanded(
                        child: TextField(
                          controller: controller,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: InputDecoration(
                            labelText: label,
                            suffixText: l10n.aedShort,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              section(
                l10n.otherOptions,
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.bolt_rounded),
                  title: Text(l10n.instantOnly),
                  subtitle: Text(l10n.instantOnlyBody),
                  value: _f.instantOnly,
                  onChanged: (v) =>
                      setState(() => _f = _f.copyWith(instantOnly: v)),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            VizoSpacing.lg,
            VizoSpacing.sm,
            VizoSpacing.lg,
            VizoSpacing.sm + MediaQuery.paddingOf(context).bottom,
          ),
          child: Row(
            children: [
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
                onPressed: () => setState(() {
                  _f = SearchFilters(query: _f.query);
                  _min.clear();
                  _max.clear();
                }),
                child: Text(l10n.clearAll),
              ),
              const Spacer(),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 50)),
                onPressed: () => Navigator.of(context).pop(_result),
                child: Text(l10n.showResults),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
