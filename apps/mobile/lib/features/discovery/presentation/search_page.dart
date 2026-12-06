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
import '../../catalog/data/emirates_repository.dart';
import '../../catalog/presentation/category_icon.dart';
import '../application/discovery_providers.dart';

/// Arguments for the results page.
class SearchRequest {
  const SearchRequest(this.filters, {this.openFilters = false});

  final SearchFilters filters;

  /// Open the filter sheet as soon as the results show.
  final bool openFilters;
}

/// Photographers whose name matches [query], for suggestions while typing.
final _nameSuggestionsProvider = FutureProvider.autoDispose
    .family<List<PhotographerSummary>, String>((ref, query) async {
  if (query.trim().length < 2) return const [];
  return ref
      .watch(discoveryRepositoryProvider)
      .search(SearchFilters(query: query), limit: 4);
});

/// Search (design P1): one field that searches everything, with
/// suggestions while typing; otherwise recent searches, types and quick
/// searches.
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _field = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _open(SearchFilters filters, {bool openFilters = false}) {
    ref.read(recentSearchesProvider.notifier).add(filters.query);
    context.push(
      AppRoutes.searchResults,
      extra: SearchRequest(filters, openFilters: openFilters),
    );
  }

  Future<void> _pickDate() async {
    final today = ref.read(todayProvider);
    final picked = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      initialDate: today,
    );
    if (picked != null) _open(SearchFilters(date: picked));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final lang = Localizations.localeOf(context).languageCode;
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final emirates = ref.watch(emiratesProvider).value ?? const <Emirate>[];
    final recent = ref.watch(recentSearchesProvider);
    final q = _query.trim();
    final ql = q.toLowerCase();

    Widget sectionTitle(String t) => Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            VizoSpacing.lg,
            VizoSpacing.lg,
            VizoSpacing.lg,
            VizoSpacing.sm,
          ),
          child: Text(
            t,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        );

    final List<Widget> body;
    if (q.isNotEmpty) {
      final names = ref.watch(_nameSuggestionsProvider(q)).value ?? const [];
      body = [
        ListTile(
          leading: const Icon(Icons.search_rounded),
          title: Text(l10n.searchFor(q)),
          onTap: () => _open(SearchFilters(query: q)),
        ),
        for (final c in categories)
          if (c.name.resolve(lang).toLowerCase().contains(ql))
            ListTile(
              leading: CategoryIcon(c.icon, size: 22),
              title: Text(c.name.resolve(lang)),
              trailing: Text(
                l10n.suggestionCategory,
                style: TextStyle(fontSize: 12, color: muted),
              ),
              onTap: () => _open(SearchFilters(categoryId: c.id)),
            ),
        for (final e in emirates)
          if (e.name.resolve(lang).toLowerCase().contains(ql))
            ListTile(
              leading: const Icon(Icons.place_outlined),
              title: Text(e.name.resolve(lang)),
              trailing: Text(
                l10n.suggestionEmirate,
                style: TextStyle(fontSize: 12, color: muted),
              ),
              onTap: () => _open(SearchFilters(emirates: {e.code})),
            ),
        for (final p in names)
          ListTile(
            leading: CircleAvatar(
              radius: 16,
              backgroundColor: VizoColors.charcoal,
              child: Text(
                p.displayName.characters.first,
                style: const TextStyle(color: VizoColors.orange, fontSize: 13),
              ),
            ),
            title: Text(p.displayName),
            trailing: Text(
              l10n.photographerLabel,
              style: TextStyle(fontSize: 12, color: muted),
            ),
            onTap: () => context.push(AppRoutes.photographer(p.id)),
          ),
      ];
    } else {
      body = [
        if (recent.isNotEmpty) ...[
          sectionTitle(l10n.recentSearches),
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: VizoSpacing.lg,
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in recent)
                  ActionChip(
                    avatar: Icon(Icons.history_rounded, size: 16, color: muted),
                    label: Text(r),
                    onPressed: () {
                      _field.text = r;
                      _open(SearchFilters(query: r));
                    },
                  ),
              ],
            ),
          ),
        ],
        sectionTitle(l10n.browseByType),
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: VizoSpacing.lg,
          ),
          child: GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.82,
            children: [
              for (final c in categories)
                _TypeTile(
                  icon: c.icon,
                  label: c.name.resolve(lang),
                  onTap: () => _open(SearchFilters(categoryId: c.id)),
                ),
            ],
          ),
        ),
        sectionTitle(l10n.quickSearch),
        for (final (icon, title, value, onTap) in [
          (
            Icons.calendar_month_outlined,
            l10n.filterDate,
            l10n.anyDay,
            () {
              _pickDate();
            },
          ),
          (
            Icons.place_outlined,
            l10n.filterEmirates,
            l10n.allEmirates,
            () => _open(const SearchFilters(), openFilters: true),
          ),
          (
            Icons.tune_rounded,
            l10n.priceAndSort,
            l10n.sortBest,
            () => _open(const SearchFilters(), openFilters: true),
          ),
        ])
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              VizoSpacing.lg,
              0,
              VizoSpacing.lg,
              VizoSpacing.xs,
            ),
            child: Material(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              child: ListTile(
                leading: Icon(icon),
                title: Text(title),
                trailing: Text(value, style: TextStyle(color: muted)),
                onTap: onTap,
              ),
            ),
          ),
      ];
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                VizoSpacing.md,
                VizoSpacing.sm,
                VizoSpacing.xs,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _field,
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      onChanged: (v) => setState(() => _query = v),
                      onSubmitted: (v) {
                        if (v.trim().isNotEmpty) {
                          _open(SearchFilters(query: v.trim()));
                        }
                      },
                      decoration: InputDecoration(
                        hintText: l10n.searchHint,
                        prefixIcon: const Icon(Icons.search_rounded),
                      ),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(minimumSize: const Size(0, 44)),
                    onPressed: () => context.pop(),
                    child: Text(l10n.cancel),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsetsDirectional.only(
                  top: VizoSpacing.xs,
                  bottom: bottomClearance(context),
                ),
                children: body,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeTile extends StatelessWidget {
  const _TypeTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final String? icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1E6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: CategoryIcon(
                  icon,
                  size: 21,
                  color: const Color(0xFFB85A12),
                ),
              ),
              const VizoGap(6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, height: 1.3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
