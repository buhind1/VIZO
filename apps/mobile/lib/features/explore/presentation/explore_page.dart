import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/layout.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../catalog/data/categories_repository.dart';
import '../../catalog/presentation/category_icon.dart';

/// Explore: browse photographers' work as a visual feed, filtered by
/// category or a quick search. Shows sample tiles until real portfolios
/// exist (Phase 1).
class ExplorePage extends ConsumerStatefulWidget {
  const ExplorePage({this.initialCategoryId, super.key});

  /// Pre-selected category, e.g. when opened from a category on Home
  /// (`/explore?category=3`).
  final int? initialCategoryId;

  @override
  ConsumerState<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends ConsumerState<ExplorePage> {
  int? _selectedCategoryId;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selectedCategoryId = widget.initialCategoryId;
  }

  @override
  void didUpdateWidget(ExplorePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCategoryId != oldWidget.initialCategoryId) {
      _selectedCategoryId = widget.initialCategoryId;
    }
  }

  static const _tilesPerCategory = 3;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final categories = ref.watch(categoriesProvider).value ?? const [];

    final query = _query.trim().toLowerCase();
    final visible = [
      for (final category in categories)
        if ((_selectedCategoryId == null ||
                category.id == _selectedCategoryId) &&
            (query.isEmpty ||
                category.name.ar.contains(query) ||
                category.name.en.toLowerCase().contains(query)))
          for (var i = 0; i < _tilesPerCategory; i++)
            (category: category, index: category.id * _tilesPerCategory + i),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navExplore)),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              VizoSpacing.md + 4,
              VizoSpacing.xs,
              VizoSpacing.md + 4,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.searchHint,
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 64,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: VizoSpacing.md + 4,
                  vertical: VizoSpacing.sm,
                ),
                children: [
                  _FilterChip(
                    label: l10n.exploreAll,
                    selected: _selectedCategoryId == null,
                    onSelected: () =>
                        setState(() => _selectedCategoryId = null),
                  ),
                  for (final category in categories)
                    _FilterChip(
                      label: category.name.resolve(languageCode),
                      selected: _selectedCategoryId == category.id,
                      onSelected: () =>
                          setState(() => _selectedCategoryId = category.id),
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: VizoSpacing.md + 4,
            ),
            sliver: SliverToBoxAdapter(
              child: Text(
                l10n.exploreSampleNote,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsetsDirectional.fromSTEB(
              VizoSpacing.md + 4,
              VizoSpacing.md + 4,
              VizoSpacing.md + 4,
              bottomClearance(context),
            ),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: VizoSpacing.sm,
                crossAxisSpacing: VizoSpacing.sm,
                childAspectRatio: 0.78,
              ),
              itemCount: visible.length,
              itemBuilder: (context, i) => _WorkTile(
                category: visible[i].category,
                index: visible[i].index,
                label: visible[i].category.name.resolve(languageCode),
                onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.comingSoon)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: VizoSpacing.xs),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => onSelected(),
      ),
    );
  }
}

/// Placeholder for one photo in a photographer's portfolio.
class _WorkTile extends StatelessWidget {
  const _WorkTile({
    required this.category,
    required this.index,
    required this.label,
    required this.onTap,
  });

  final PhotoCategory category;
  final int index;
  final String label;
  final VoidCallback onTap;

  static const _backgrounds = [
    VizoColors.peach,
    VizoColors.charcoal,
    Color(0xFFF3E7DA),
    Color(0xFFFFD2B0),
    Color(0xFF3A3A3E),
    Color(0xFFEDE6DC),
  ];

  @override
  Widget build(BuildContext context) {
    final background = _backgrounds[index % _backgrounds.length];
    final isDark = background.computeLuminance() < 0.2;

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(VizoRadii.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Center(
              child: CategoryIcon(
                category.icon,
                size: 40,
                color: isDark ? VizoColors.orange : VizoColors.charcoal,
              ),
            ),
            PositionedDirectional(
              start: VizoSpacing.sm,
              bottom: VizoSpacing.sm,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: VizoColors.surface,
                  borderRadius: BorderRadius.circular(VizoRadii.pill),
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: VizoSpacing.sm,
                    vertical: VizoSpacing.xxs,
                  ),
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: VizoColors.text,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
