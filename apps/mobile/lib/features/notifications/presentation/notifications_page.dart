import 'package:material_ui/material_ui.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../l10n/app_localizations.dart';

/// Opened from the bell on the home screen. Two sections: notifications
/// (booking updates, replies) and messages (chats with photographers).
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.notificationsTitle),
          bottom: TabBar(
            tabs: [
              Tab(
                icon: const Icon(Icons.notifications_none_rounded),
                text: l10n.tabNotifications,
              ),
              Tab(
                icon: const Icon(Icons.chat_bubble_outline_rounded),
                text: l10n.tabMessages,
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            VizoEmptyState(
              icon: Icons.notifications_none_rounded,
              title: l10n.notificationsEmptyTitle,
              message: l10n.notificationsEmptyMessage,
            ),
            VizoEmptyState(
              icon: Icons.chat_bubble_outline_rounded,
              title: l10n.messagesEmptyTitle,
              message: l10n.messagesEmptyMessage,
            ),
          ],
        ),
      ),
    );
  }
}
