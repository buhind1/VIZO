import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../core/layout.dart';
import '../../../core/widgets/plain_rows.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/application/auth_providers.dart';
import '../../settings/application/app_settings_controller.dart';

/// Public web address of a photographer's page (for "share my profile").
String publicProfileLink(String photographerId) {
  const fallback = 'https://buhind1.github.io/VIZO/';
  final base = kIsWeb ? Uri.base.removeFragment().toString() : fallback;
  return '$base#${AppRoutes.photographer(photographerId)}';
}

/// "Account" tab (design F1): header, quick actions, borderless rows.
class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authStateProvider).value;
    final profile = ref.watch(myProfileProvider).value;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsetsDirectional.only(bottom: bottomClearance(context)),
          children: [
            if (user == null)
              const _SignedOutHeader()
            else ...[
              _Header(user: user, profile: profile),
              _QuickActions(user: user, profile: profile),
              if (profile?.needsOnboarding ?? false)
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    VizoSpacing.lg,
                    0,
                    VizoSpacing.lg,
                    VizoSpacing.md,
                  ),
                  child: FilledButton.icon(
                    onPressed: () => context.push(AppRoutes.onboarding),
                    icon: const Icon(Icons.how_to_reg_outlined),
                    label: Text(l10n.finishAccount),
                  ),
                ),
            ],
            const PlainDivider(inset: 0),
            const _SettingsRows(),
            if (user != null) ...[
              const PlainDivider(),
              PlainRow(
                icon: Icons.logout_rounded,
                label: l10n.signOut,
                onTap: () => ref.read(authRepositoryProvider).signOut(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.user, required this.profile});

  final AppUser user;
  final UserProfile? profile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final name = profile?.fullName;
    final initial =
        (name == null || name.isEmpty) ? '؟' : name.characters.first;
    final roleLabel = switch (profile?.role) {
      UserRole.photographer => l10n.rolePhotographer,
      UserRole.admin => l10n.roleAdmin,
      _ => l10n.roleClient,
    };

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        VizoSpacing.lg,
        VizoSpacing.md,
        VizoSpacing.sm,
        VizoSpacing.md,
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: VizoColors.orange,
            child: Text(
              initial,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: VizoColors.text,
              ),
            ),
          ),
          const VizoGap(VizoSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    const VizoGap(VizoSpacing.xs),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(VizoRadii.pill),
                      ),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: VizoSpacing.xs,
                          vertical: 1,
                        ),
                        child: Text(
                          roleLabel,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (user.email != null)
                  Text(
                    user.email!,
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: l10n.notificationsTitle,
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: () => context.push(AppRoutes.notifications),
          ),
        ],
      ),
    );
  }
}

/// Square shortcut tiles under the header; the first one is the main action.
class _QuickActions extends ConsumerWidget {
  const _QuickActions({required this.user, required this.profile});

  final AppUser user;
  final UserProfile? profile;

  Future<void> _becomePhotographer(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(profileRepositoryProvider)
          .becomePhotographer(profile?.fullName ?? '');
      ref.invalidate(myProfileProvider);
      messenger.showSnackBar(SnackBar(content: Text(l10n.nowPhotographer)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isPhotographer = profile?.isPhotographer ?? false;

    final tiles = isPhotographer
        ? [
            _Tile(
              icon: Icons.dashboard_outlined,
              label: l10n.quickDashboard,
              primary: true,
              onTap: () => context.go(AppRoutes.dashboard),
            ),
            _Tile(
              icon: Icons.edit_outlined,
              label: l10n.quickEdit,
              onTap: () => context.go(AppRoutes.editProfile),
            ),
            _Tile(
              icon: Icons.ios_share_rounded,
              label: l10n.quickShare,
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);
                await Clipboard.setData(
                  ClipboardData(text: publicProfileLink(user.id)),
                );
                messenger.showSnackBar(
                  SnackBar(content: Text(l10n.linkCopied)),
                );
              },
            ),
            _Tile(
              icon: Icons.visibility_outlined,
              label: l10n.quickPreview,
              onTap: () => context.push(AppRoutes.photographer(user.id)),
            ),
          ]
        : [
            _Tile(
              icon: Icons.photo_camera_outlined,
              label: l10n.becomePhotographer,
              primary: true,
              onTap: () => _becomePhotographer(context, ref),
            ),
            _Tile(
              icon: Icons.edit_outlined,
              label: l10n.quickEdit,
              onTap: () => context.go(AppRoutes.editProfile),
            ),
            _Tile(
              icon: Icons.event_note_outlined,
              label: l10n.navBookings,
              onTap: () => context.go(AppRoutes.bookings),
            ),
          ];

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        VizoSpacing.lg,
        0,
        VizoSpacing.lg,
        VizoSpacing.md,
      ),
      child: Row(
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) const VizoGap(VizoSpacing.xs),
            Expanded(child: tiles[i]),
          ],
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final background = primary
        ? (isDark ? VizoColors.orange : VizoColors.charcoal)
        : scheme.onSurface.withValues(alpha: 0.06);
    final foreground = primary
        ? (isDark ? VizoColors.text : Colors.white)
        : scheme.onSurface;

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(VizoRadii.md + 2),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            vertical: VizoSpacing.sm,
            horizontal: VizoSpacing.xxs,
          ),
          child: Column(
            children: [
              Icon(icon, size: 22, color: foreground),
              const VizoGap(VizoSpacing.xs),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: foreground),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SignedOutHeader extends StatelessWidget {
  const _SignedOutHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        VizoSpacing.lg,
        VizoSpacing.lg,
        VizoSpacing.lg,
        VizoSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.navAccount, style: theme.textTheme.headlineMedium),
          const VizoGap(VizoSpacing.md),
          Text(l10n.accountSignInTitle, style: theme.textTheme.titleMedium),
          const VizoGap(VizoSpacing.xxs),
          Text(
            l10n.accountSignInMessage,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const VizoGap(VizoSpacing.md),
          FilledButton(
            onPressed: () => context.push(AppRoutes.signIn),
            child: Text(l10n.accountSignInButton),
          ),
        ],
      ),
    );
  }
}

class _SettingsRows extends ConsumerWidget {
  const _SettingsRows();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(appSettingsProvider);
    final signedIn = ref.watch(authStateProvider).value != null;
    void comingSoon() => ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.comingSoon)));

    final themeLabel = switch (settings.themeMode) {
      ThemeMode.light => l10n.themeLight,
      ThemeMode.dark => l10n.themeDark,
      _ => l10n.themeSystem,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlainSectionTitle(l10n.sectionAccount),
        if (signedIn) ...[
          PlainRow(
            icon: Icons.person_outline_rounded,
            label: l10n.personalInfo,
            onTap: () => context.go(AppRoutes.editProfile),
          ),
          PlainRow(
            icon: Icons.favorite_border_rounded,
            label: l10n.favoritesTitle,
            onTap: () => context.push(AppRoutes.favorites),
          ),
          PlainRow(
            icon: Icons.notifications_none_rounded,
            label: l10n.notificationsTitle,
            onTap: () => context.push(AppRoutes.notifications),
          ),
        ],
        PlainRow(
          icon: Icons.language_rounded,
          label: l10n.settingsLanguage,
          value: settings.locale.languageCode == 'en' ? 'English' : 'العربية',
          onTap: () => context.go(AppRoutes.settings),
        ),
        PlainRow(
          icon: Icons.dark_mode_outlined,
          label: l10n.settingsAppearance,
          value: themeLabel,
          onTap: () => context.go(AppRoutes.settings),
        ),
        PlainSectionTitle(l10n.sectionSupport),
        PlainRow(
          icon: Icons.help_outline_rounded,
          label: l10n.helpCenter,
          onTap: comingSoon,
        ),
        PlainRow(
          icon: Icons.shield_outlined,
          label: l10n.privacyAndTerms,
          onTap: comingSoon,
        ),
      ],
    );
  }
}
