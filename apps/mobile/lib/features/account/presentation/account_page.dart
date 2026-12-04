import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../l10n/app_localizations.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navAccount)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(VizoSpacing.md),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsetsDirectional.all(VizoSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.accountSignInTitle,
                      style: theme.textTheme.titleLarge),
                  const VizoGap(VizoSpacing.xs),
                  Text(
                    l10n.accountSignInMessage,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const VizoGap(VizoSpacing.md),
          Card(
            child: ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: Text(l10n.settingsTitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go(AppRoutes.settings),
            ),
          ),
        ],
      ),
    );
  }
}
