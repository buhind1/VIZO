import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../l10n/app_localizations.dart';
import '../../availability/presentation/availability_calendar.dart';
import '../../catalog/data/categories_repository.dart';
import '../../catalog/data/emirates_repository.dart';
import '../../photographer/presentation/formatting.dart';
import '../../portfolio/application/portfolio_providers.dart';
import '../application/discovery_providers.dart';

/// An image from the portfolio bucket by its storage path.
ImageProvider storageImage(WidgetRef ref, String path) => ref
    .read(portfolioRepositoryProvider)
    .imageFor(PortfolioItem(id: path, storagePath: path));

/// "4.9 (32)" or "جديد".
String ratingText(AppLocalizations l10n, double avg, int count) =>
    count == 0 ? l10n.newPhotographer : '${avg.toStringAsFixed(1)} ($count)';

/// "أعراس · دبي" from a specialty and an emirate code.
String specialtyLine(
  WidgetRef ref,
  BuildContext context,
  int? specialtyId,
  String? emirate,
) {
  final lang = Localizations.localeOf(context).languageCode;
  final categories = ref.watch(categoriesProvider).value ?? const [];
  final emirates = ref.watch(emiratesProvider).value ?? const <Emirate>[];
  return [
    for (final c in categories)
      if (c.id == specialtyId) c.name.resolve(lang),
    for (final e in emirates)
      if (e.code == emirate) e.name.resolve(lang),
  ].join(' · ');
}

/// Saves or removes a photographer, asking guests to sign in first.
Future<void> toggleFavorite(
  BuildContext context,
  WidgetRef ref,
  String photographerId, {
  required bool signedIn,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  if (!signedIn) {
    messenger.showSnackBar(SnackBar(
      content: Text(l10n.signInToSave),
      action: SnackBarAction(
        label: l10n.signInTitle,
        onPressed: () => context.push(AppRoutes.signIn),
      ),
    ));
    return;
  }
  try {
    final saved =
        await ref.read(favoriteIdsProvider.notifier).toggle(photographerId);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content:
            Text(saved ? l10n.savedToFavorites : l10n.removedFromFavorites),
      ));
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
  }
}

/// A photographer in search results or favourites (design P1).
class PhotographerResultCard extends ConsumerWidget {
  const PhotographerResultCard({
    required this.summary,
    this.date,
    this.trailing,
    super.key,
  });

  final PhotographerSummary summary;

  /// The searched date, for the availability line.
  final DateTime? date;

  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final s = summary;
    final line = specialtyLine(ref, context, s.specialtyCategoryId, s.baseEmirate);

    Widget? availability;
    if (s.available case final free? when date != null) {
      final tone = free >= s.teamSize
          ? DayTone.allFree
          : free == 1
              ? DayTone.last
              : DayTone.some;
      final color = ToneColors.of(tone).$1;
      availability = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const VizoGap(6),
          Text(
            l10n.availableOn(free, longDate(l10n, date!)),
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      );
    }

    return InkWell(
      onTap: () => context.push(AppRoutes.photographer(s.id)),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          VizoSpacing.lg,
          VizoSpacing.md,
          VizoSpacing.lg,
          VizoSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: VizoColors.charcoal,
                  child: Text(
                    s.displayName.characters.first,
                    style: const TextStyle(
                      color: VizoColors.orange,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const VizoGap(VizoSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.displayName,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (line.isNotEmpty)
                        Text(line, style: TextStyle(fontSize: 12.5, color: muted)),
                    ],
                  ),
                ),
                const Icon(Icons.star_rounded, size: 16, color: VizoColors.orange),
                const VizoGap(3),
                Text(
                  ratingText(l10n, s.ratingAvg, s.ratingCount),
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            if (s.covers.isNotEmpty) ...[
              const VizoGap(VizoSpacing.sm),
              Row(
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const VizoGap(4),
                    Expanded(
                      child: AspectRatio(
                        aspectRatio: 1.1,
                        child: i < s.covers.length
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image(
                                  image: storageImage(ref, s.covers[i]),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const ColoredBox(
                                    color: VizoColors.peach,
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ],
                ],
              ),
            ],
            const VizoGap(VizoSpacing.sm),
            Row(
              children: [
                Expanded(child: availability ?? const SizedBox.shrink()),
                if (s.minPriceFils case final price?)
                  Text(
                    l10n.fromPrice(formatAed(l10n, price)),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
