import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../l10n/app_localizations.dart';
import '../../portfolio/presentation/work_thumb.dart';
import 'photographer_chrome.dart';

/// The top of a photographer's page (design R6): their work seen through a
/// large lens, with small lenses below to switch it and one for all work.
class LensHeader extends StatefulWidget {
  const LensHeader({required this.data, super.key});

  final PublicPhotographer data;

  @override
  State<LensHeader> createState() => _LensHeaderState();
}

class _LensHeaderState extends State<LensHeader> {
  static const _thumbs = 4;
  static const _thumbSize = 62.0;

  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final data = widget.data;
    final id = data.profile.id;
    final items = data.portfolio.take(_thumbs).toList();
    final selected =
        items.isEmpty ? null : items[math.min(_selected, items.length - 1)];
    final top = MediaQuery.paddingOf(context).top;
    final surface = Theme.of(context).colorScheme.surface;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final lens = math.min(width - 70, 320.0);
        final lensTop = top + 70;
        final height = lensTop + lens + (items.isEmpty ? 16 : 76);

        return SizedBox(
          height: height,
          child: Stack(
            children: [
              Positioned.fill(
                child: OrangeCurve(
                  edge: lensTop + lens * 0.54,
                  dip: lens * 0.46,
                ),
              ),
              Positioned(
                top: lensTop,
                left: (width - lens) / 2,
                width: lens,
                height: lens,
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    color: VizoColors.charcoal,
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: ClipOval(
                      child: selected == null
                          ? _Initial(name: data.profile.displayName)
                          : AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              child: SizedBox.expand(
                                key: ValueKey(selected.id),
                                child: WorkThumb(
                                  item: selected,
                                  badge: ClipBadge.none,
                                  semanticLabel: data.profile.displayName,
                                  onTap: () => context.push(
                                    AppRoutes.photographerWorkItem(
                                      id,
                                      selected.id,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              if (selected != null && selected.isVideo)
                Positioned(
                  top: lensTop,
                  left: (width - lens) / 2,
                  width: lens,
                  height: lens,
                  child: const IgnorePointer(
                    child: Center(
                      child: PlayBadge(
                        size: 68,
                        background: VizoColors.orange,
                        foreground: VizoColors.text,
                      ),
                    ),
                  ),
                ),
              if (items.isNotEmpty)
                PositionedDirectional(
                  start: 0,
                  end: 0,
                  bottom: 6,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i <= items.length; i++)
                        Padding(
                          padding: EdgeInsetsDirectional.only(
                            start: i == 0 ? 0 : 8,
                            bottom: _lift(i, items.length + 1),
                          ),
                          child: i == items.length
                              ? _AllWork(
                                  size: _thumbSize,
                                  surface: surface,
                                  onTap: () => context.push(
                                    AppRoutes.photographerWork(id),
                                  ),
                                )
                              : _Thumb(
                                  item: items[i],
                                  size: _thumbSize,
                                  surface: surface,
                                  selected: items[i] == selected,
                                  label: items[i].isVideo
                                      ? l10n.workClip(i + 1)
                                      : l10n.workPhoto(i + 1),
                                  onTap: () => setState(() => _selected = i),
                                ),
                        ),
                    ],
                  ),
                ),
              PositionedDirectional(
                top: top + 10,
                start: VizoSpacing.md,
                end: VizoSpacing.md,
                child: Row(
                  children: [
                    RoundButton(
                      icon: Icons.arrow_back_rounded,
                      label: MaterialLocalizations.of(context).backButtonTooltip,
                      onTap: () => goBack(context, AppRoutes.home),
                    ),
                    const Spacer(),
                    RoundButton(
                      icon: Icons.ios_share_rounded,
                      label: l10n.quickShare,
                      onTap: () => sharePhotographer(context, id),
                    ),
                    const VizoGap(VizoSpacing.xs),
                    FavoriteButton(photographerId: id),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// The small lenses follow the big one's edge: higher towards the sides.
  static double _lift(int index, int count) {
    final fromMiddle = index - (count - 1) / 2;
    return fromMiddle * fromMiddle * 7.5;
  }
}

class _Initial extends StatelessWidget {
  const _Initial({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: VizoColors.charcoal,
      child: Center(
        child: Text(
          name.characters.firstOrNull ?? '',
          style: const TextStyle(
            fontSize: 96,
            fontWeight: FontWeight.w700,
            color: VizoColors.orange,
          ),
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.item,
    required this.size,
    required this.surface,
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final PortfolioItem item;
  final double size;
  final Color surface;
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: selected ? VizoColors.orange : surface,
          shape: BoxShape.circle,
        ),
        child: ClipOval(
          child: WorkThumb(
            item: item,
            badge: ClipBadge.icon,
            semanticLabel: label,
            onTap: onTap,
          ),
        ),
      ),
    );
  }
}

class _AllWork extends StatelessWidget {
  const _AllWork({
    required this.size,
    required this.surface,
    required this.onTap,
  });

  final double size;
  final Color surface;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Tooltip(
      message: l10n.allWorkLabel,
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: surface, shape: BoxShape.circle),
        child: Material(
          color: VizoColors.orange,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.grid_view_rounded,
                    size: 19,
                    color: VizoColors.text,
                  ),
                  Text(
                    l10n.allWorkShort,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: VizoColors.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
