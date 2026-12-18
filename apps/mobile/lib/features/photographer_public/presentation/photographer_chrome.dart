import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../l10n/app_localizations.dart';
import '../../account/presentation/account_page.dart' show publicProfileLink;
import '../../auth/application/auth_providers.dart';
import '../../discovery/application/discovery_providers.dart';
import '../../discovery/presentation/discovery_widgets.dart';
import '../../photographer/presentation/formatting.dart';

/// A round 44-point button for use over photos and the orange header.
class RoundButton extends StatelessWidget {
  const RoundButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.background = Colors.white,
    this.foreground = VizoColors.text,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: label,
      onPressed: onTap,
      icon: Icon(icon, size: 21, color: foreground),
      style: IconButton.styleFrom(
        backgroundColor: background,
        fixedSize: const Size.square(44),
        minimumSize: const Size.square(44),
        padding: EdgeInsets.zero,
      ),
    );
  }
}

/// Goes back, or to [fallback] when the page was opened from a link.
void goBack(BuildContext context, String fallback) =>
    context.canPop() ? context.pop() : context.go(fallback);

Future<void> sharePhotographer(BuildContext context, String id) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  await Clipboard.setData(ClipboardData(text: publicProfileLink(id)));
  messenger.showSnackBar(SnackBar(content: Text(l10n.linkCopiedGeneric)));
}

/// Booking opens here once the booking flow is built.
void startBooking(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).comingSoon)),
    );
}

/// "Book · from AED 900", or just "Book" when there are no packages.
String bookLabel(AppLocalizations l10n, List<PhotoPackage> packages) {
  final price = lowestPrice(packages);
  return price == null ? l10n.bookCta : l10n.bookFrom(formatAed(l10n, price));
}

int? lowestPrice(List<PhotoPackage> packages) => packages.isEmpty
    ? null
    : packages.map((p) => p.priceFils).reduce((a, b) => a < b ? a : b);

class FavoriteButton extends ConsumerWidget {
  const FavoriteButton({
    required this.photographerId,
    this.background = Colors.white,
    this.foreground = VizoColors.text,
    super.key,
  });

  final String photographerId;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved =
        ref.watch(favoriteIdsProvider).value?.contains(photographerId) ?? false;
    final signedIn = ref.watch(authStateProvider).value != null;
    return RoundButton(
      icon: saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      label: AppLocalizations.of(context).feedSave,
      background: background,
      foreground: saved ? VizoColors.orange : foreground,
      onTap: () =>
          toggleFavorite(context, ref, photographerId, signedIn: signedIn),
    );
  }
}

/// Orange with a page-coloured lower edge that dips in the middle.
class OrangeCurve extends StatelessWidget {
  const OrangeCurve({required this.edge, required this.dip, super.key});

  /// Height of the curve at the sides, and how much lower the middle of the
  /// curve's pull is.
  final double edge;
  final double dip;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _CurvePainter(edge, dip),
        size: Size.infinite,
      );
}

class _CurvePainter extends CustomPainter {
  const _CurvePainter(this.edge, this.dip);

  final double edge;
  final double dip;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..lineTo(0, edge)
      ..quadraticBezierTo(size.width / 2, edge + dip, size.width, edge)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = VizoColors.orange);
  }

  @override
  bool shouldRepaint(_CurvePainter old) => old.edge != edge || old.dip != dip;
}

/// Shown while a photographer loads, or when they can't be shown.
class PhotographerFallback extends StatelessWidget {
  const PhotographerFallback.loading({super.key})
      : icon = null,
        title = null;

  const PhotographerFallback.message({
    required IconData this.icon,
    required String this.title,
    super.key,
  });

  final IconData? icon;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => goBack(context, AppRoutes.home)),
      ),
      body: icon == null
          ? const Center(child: CircularProgressIndicator())
          : VizoEmptyState(icon: icon!, title: title!),
    );
  }
}

/// Builds [builder] once the photographer has loaded.
Widget whenPhotographerLoaded(
  BuildContext context,
  AsyncValue<PublicPhotographer?> data,
  Widget Function(PublicPhotographer) builder,
) {
  final l10n = AppLocalizations.of(context);
  return data.when(
    loading: () => const PhotographerFallback.loading(),
    error: (_, _) => PhotographerFallback.message(
      icon: Icons.cloud_off_outlined,
      title: l10n.errorGeneric,
    ),
    data: (p) => p == null
        ? PhotographerFallback.message(
            icon: Icons.person_off_outlined,
            title: l10n.photographerNotFound,
          )
        : builder(p),
  );
}
