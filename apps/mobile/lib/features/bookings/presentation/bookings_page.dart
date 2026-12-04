import 'package:material_ui/material_ui.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../l10n/app_localizations.dart';

class BookingsPage extends StatelessWidget {
  const BookingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navBookings)),
      body: VizoEmptyState(
        icon: Icons.event_available_outlined,
        title: l10n.bookingsEmptyTitle,
        message: l10n.bookingsEmptyMessage,
      ),
    );
  }
}
