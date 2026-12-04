import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../l10n/app_localizations.dart';
import '../application/auth_providers.dart';
import '../data/auth_repository.dart';
import 'auth_messages.dart';

/// Step 1 of sign-in: the email address. No password — a code is emailed.
class SignInPage extends ConsumerStatefulWidget {
  const SignInPage({super.key});

  @override
  ConsumerState<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends ConsumerState<SignInPage> {
  final _email = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final email = _email.text;
    if (!isValidEmail(email)) {
      setState(() => _error = l10n.errorInvalidEmail);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).sendEmailCode(email);
      if (!mounted) return;
      context.push(
        '${AppRoutes.verifyCode}?email=${Uri.encodeQueryComponent(normalizeEmail(email))}',
      );
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.signInTitle)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(VizoSpacing.lg),
        children: [
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: VizoLogo(size: 34),
          ),
          const VizoGap(VizoSpacing.lg),
          Text(
            l10n.signInHeadline,
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const VizoGap(VizoSpacing.xs),
          Text(
            l10n.signInSubtitle,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const VizoGap(VizoSpacing.lg),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textDirection: TextDirection.ltr,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _busy ? null : _submit(),
            decoration: InputDecoration(
              labelText: l10n.emailLabel,
              prefixIcon: const Icon(Icons.mail_outline),
              errorText: _error,
            ),
          ),
          const VizoGap(VizoSpacing.lg),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : Text(l10n.sendCode),
          ),
        ],
      ),
    );
  }
}
