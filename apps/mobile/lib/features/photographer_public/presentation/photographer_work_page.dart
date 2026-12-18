import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../core/layout.dart';
import '../../../l10n/app_localizations.dart';
import '../../portfolio/application/portfolio_providers.dart';
import '../../portfolio/presentation/work_thumb.dart';
import 'photographer_chrome.dart';
import 'work_filter.dart';

/// All of a photographer's photos and clips (design S1): an orange header, a
/// filter, then a grid that opens with one large tile.
class PhotographerWorkPage extends ConsumerWidget {
  const PhotographerWorkPage({required this.photographerId, super.key});

  final String photographerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => whenPhotographerLoaded(
        context,
        ref.watch(publicPhotographerProvider(photographerId)),
        (data) => _WorkBody(data: data),
      );
}

class _WorkBody extends StatefulWidget {
  const _WorkBody({required this.data});

  final PublicPhotographer data;

  @override
  State<_WorkBody> createState() => _WorkBodyState();
}

class _WorkBodyState extends State<_WorkBody> {
  static const _gap = 6.0;

  WorkFilter _filter = WorkFilter.all;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final data = widget.data;
    final id = data.profile.id;
    final all = data.portfolio;
    final clips = WorkFilter.clips.apply(all).length;
    final photos = all.length - clips;
    final items = _filter.apply(all);
    // The opening block is one large tile beside two small ones.
    final opening = items.length >= 3 ? 3 : 0;
    final top = MediaQuery.paddingOf(context).top;

    Widget tile(int i) => ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: WorkThumb(
            item: items[i],
            semanticLabel: items[i].isVideo
                ? l10n.workClip(i + 1)
                : l10n.workPhoto(i + 1),
            onTap: () => context.push(
              AppRoutes.photographerWorkItem(
                id,
                items[i].id,
                filter: _filter.name,
              ),
            ),
          ),
        );

    return Scaffold(
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: VizoSpacing.md),
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: theme.brightness == Brightness.dark
                ? VizoColors.orange
                : VizoColors.charcoal,
            foregroundColor: theme.brightness == Brightness.dark
                ? VizoColors.text
                : Colors.white,
            minimumSize: const Size.fromHeight(56),
            shape: const StadiumBorder(),
            elevation: 6,
          ),
          onPressed: () => startBooking(context),
          child: Text(bookLabel(l10n, data.packages)),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: SizedBox(
              height: top + 134,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: OrangeCurve(edge: top + 78, dip: 92),
                  ),
                  PositionedDirectional(
                    top: top + 10,
                    start: VizoSpacing.md,
                    end: VizoSpacing.md,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RoundButton(
                          icon: Icons.arrow_back_rounded,
                          label: MaterialLocalizations.of(context)
                              .backButtonTooltip,
                          onTap: () =>
                              goBack(context, AppRoutes.photographer(id)),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: VizoSpacing.xs,
                            ),
                            child: Column(
                              children: [
                                Text(
                                  l10n.workOf(data.profile.displayName),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w700,
                                    color: VizoColors.text,
                                  ),
                                ),
                                Text(
                                  [
                                    if (photos > 0) l10n.photosCount(photos),
                                    if (clips > 0) l10n.clipsCount(clips),
                                  ].join(' · '),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: VizoColors.text,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        RoundButton(
                          icon: Icons.ios_share_rounded,
                          label: l10n.quickShare,
                          onTap: () => sharePhotographer(context, id),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: VizoSpacing.md),
            sliver: SliverToBoxAdapter(
              child: _FilterBar(
                labels: [
                  l10n.filterAllCount(all.length),
                  l10n.filterPhotosCount(photos),
                  l10n.filterClipsCount(clips),
                ],
                selected: _filter.index,
                onSelect: (i) =>
                    setState(() => _filter = WorkFilter.values[i]),
              ),
            ),
          ),
          if (items.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.symmetric(
                horizontal: VizoSpacing.lg,
                vertical: VizoSpacing.xxl,
              ),
              sliver: SliverToBoxAdapter(
                child: Text(
                  switch (_filter) {
                    WorkFilter.all => l10n.noWorkYet,
                    WorkFilter.photos => l10n.noPhotosYet,
                    WorkFilter.clips => l10n.noClipsYet,
                  },
                  textAlign: TextAlign.center,
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
            )
          else ...[
            if (opening > 0)
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  VizoSpacing.md,
                  VizoSpacing.md,
                  VizoSpacing.md,
                  _gap,
                ),
                sliver: SliverToBoxAdapter(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final small = (constraints.maxWidth - _gap * 2) / 3;
                      return SizedBox(
                        height: small * 2 + _gap,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(width: small * 2 + _gap, child: tile(0)),
                            const SizedBox(width: _gap),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(child: tile(1)),
                                  const SizedBox(height: _gap),
                                  Expanded(child: tile(2)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            SliverPadding(
              padding: EdgeInsetsDirectional.fromSTEB(
                VizoSpacing.md,
                opening > 0 ? 0 : VizoSpacing.md,
                VizoSpacing.md,
                bottomClearance(context, extra: 96),
              ),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: _gap,
                  crossAxisSpacing: _gap,
                ),
                itemCount: items.length - opening,
                itemBuilder: (context, i) => tile(i + opening),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.labels,
    required this.selected,
    required this.onSelect,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(VizoRadii.lg),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                selected: i == selected,
                button: true,
                child: Material(
                  color:
                      i == selected ? VizoColors.orange : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onSelect(i),
                    child: SizedBox(
                      height: 44,
                      child: Center(
                        child: Text(
                          labels[i],
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: i == selected
                                ? VizoColors.text
                                : scheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
