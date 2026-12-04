import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../l10n/app_localizations.dart';
import '../application/auth_providers.dart';
import '../data/auth_repository.dart';
import 'auth_messages.dart';
import 'auth_widgets.dart';

/// Create an account with email and password. A 6-digit code is emailed to
/// confirm the address.
class SignUpPage extends ConsumerStatefulWidget {
  const SignUpPage({super.key});

  @override
  ConsumerState<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends ConsumerState<SignUpPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _emailError;
  String? _passwordError;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _emailError = isValidEmail(_email.text) ? null : l10n.errorInvalidEmail;
      _passwordError =
          isValidPassword(_password.text) ? null : l10n.errorWeakPassword;
      _error = null;
    });
    if (_emailError != null || _passwordError != null) return;

    setState(() => _busy = true);
    try {
      final needsCode = await ref
          .read(authRepositoryProvider)
          .signUp(email: _email.text, password: _password.text);
      if (!mounted) return;
      if (!needsCode) {
        await goAfterSignIn(context, ref);
        return;
      }
      context.push(
        '${AppRoutes.verifyCode}?email=${Uri.encodeQueryComponent(normalizeEmail(_email.text))}',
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
      appBar: AppBar(title: Text(l10n.createAccount)),
      body: AutofillGroup(
        child: ListView(
          padding: const EdgeInsetsDirectional.all(VizoSpacing.lg),
          children: [
            Text(
              l10n.signUpHeadline,
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const VizoGap(VizoSpacing.lg),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textDirection: TextDirection.ltr,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: l10n.emailLabel,
                prefixIcon: const Icon(Icons.mail_outline),
                errorText: _emailError,
              ),
            ),
            const VizoGap(VizoSpacing.md),
            PasswordField(
              controller: _password,
              label: l10n.passwordLabel,
              helperText: l10n.passwordRule(minPasswordLength),
              errorText: _passwordError,
              isNew: true,
              onSubmitted: (_) => _busy ? null : _submit(),
            ),
            const VizoGap(VizoSpacing.lg),
            if (_error != null) ...[
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
              const VizoGap(VizoSpacing.sm),
            ],
            BusyButton(
              label: l10n.createAccount,
              busy: _busy,
              onPressed: _submit,
            ),
            const VizoGap(VizoSpacing.lg),
            const SocialSignInButtons(),
            const VizoGap(VizoSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(l10n.haveAccountQuestion),
                TextButton(
                  onPressed: () => context.pop(),
                  child: Text(l10n.signInButton),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
