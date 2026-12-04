import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../core/providers.dart';
import '../../../l10n/app_localizations.dart';
import '../application/auth_providers.dart';
import '../data/auth_repository.dart';
import 'auth_messages.dart';

/// Password field with a show/hide button.
class PasswordField extends StatefulWidget {
  const PasswordField({
    required this.controller,
    required this.label,
    this.errorText,
    this.helperText,
    this.isNew = false,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String? errorText;
  final String? helperText;

  /// True when choosing a new password (helps password managers).
  final bool isNew;
  final ValueChanged<String>? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextField(
      controller: widget.controller,
      obscureText: !_visible,
      textDirection: TextDirection.ltr,
      autofillHints: [
        widget.isNew ? AutofillHints.newPassword : AutofillHints.password,
      ],
      onSubmitted: widget.onSubmitted,
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: const Icon(Icons.lock_outline),
        helperText: widget.helperText,
        errorText: widget.errorText,
        suffixIcon: IconButton(
          tooltip: _visible ? l10n.hidePassword : l10n.showPassword,
          icon: Icon(_visible ? Icons.visibility_off : Icons.visibility),
          onPressed: () => setState(() => _visible = !_visible),
        ),
      ),
    );
  }
}

class BusyButton extends StatelessWidget {
  const BusyButton({
    required this.label,
    required this.busy,
    required this.onPressed,
    super.key,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: busy ? null : onPressed,
      child: busy
          ? const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : Text(label),
    );
  }
}

/// "or" divider followed by the Apple and Google buttons.
class SocialSignInButtons extends ConsumerWidget {
  const SocialSignInButtons({super.key});

  Future<void> _signIn(
    BuildContext context,
    WidgetRef ref,
    SocialProvider provider,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final enabled = ref.read(isDemoModeProvider) ||
        ref.read(appConfigProvider).socialProviders.contains(provider.name);
    if (!enabled) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.providerComingSoon)));
      return;
    }
    try {
      await ref.read(authRepositoryProvider).signInWith(provider);
      // On the web and phones the provider opens and returns to the app; in
      // the demo the user is signed in immediately.
      if (ref.read(isDemoModeProvider) && context.mounted) {
        context.go(AppRoutes.account);
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(authErrorMessage(l10n, e))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: VizoSpacing.sm,
              ),
              child: Text(
                l10n.orDivider,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const VizoGap(VizoSpacing.md),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
          ),
          onPressed: () => _signIn(context, ref, SocialProvider.apple),
          icon: const Icon(Icons.apple, size: 22),
          label: Text(l10n.continueWithApple),
        ),
        const VizoGap(VizoSpacing.sm),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF1F1F1F),
          ),
          onPressed: () => _signIn(context, ref, SocialProvider.google),
          icon: const Text(
            'G',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF4285F4),
            ),
          ),
          label: Text(l10n.continueWithGoogle),
        ),
      ],
    );
  }
}

/// After sign-in: new accounts finish onboarding, others go to the account.
Future<void> goAfterSignIn(BuildContext context, WidgetRef ref) async {
  final profile = await ref.read(profileRepositoryProvider).fetchMyProfile();
  ref.invalidate(myProfileProvider);
  if (!context.mounted) return;
  context.go(
    profile == null || profile.needsOnboarding
        ? AppRoutes.onboarding
        : AppRoutes.account,
  );
}
