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

/// Sign in with email and password, or with Apple / Google.
class SignInPage extends ConsumerStatefulWidget {
  const SignInPage({super.key});

  @override
  ConsumerState<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends ConsumerState<SignInPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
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
      _busy = true;
      _error = null;
    });
    final repo = ref.read(authRepositoryProvider);
    try {
      await repo.signIn(email: _email.text, password: _password.text);
      if (mounted) await goAfterSignIn(context, ref);
    } on AuthFailure catch (e) {
      if (e.kind == AuthFailureKind.emailNotConfirmed) {
        // Send a fresh code and finish confirming the email.
        try {
          await repo.resendSignUpCode(_email.text);
        } catch (_) {}
        if (mounted) {
          context.push(
            '${AppRoutes.verifyCode}?email=${Uri.encodeQueryComponent(normalizeEmail(_email.text))}',
          );
        }
      } else if (mounted) {
        setState(() => _error = authErrorMessage(l10n, e));
      }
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
      body: AutofillGroup(
        child: ListView(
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
              ),
            ),
            const VizoGap(VizoSpacing.md),
            PasswordField(
              controller: _password,
              label: l10n.passwordLabel,
              onSubmitted: (_) => _busy ? null : _submit(),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () => context.push(AppRoutes.forgotPassword),
                child: Text(l10n.forgotPassword),
              ),
            ),
            if (_error != null) ...[
              Text(
                _error!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
              const VizoGap(VizoSpacing.sm),
            ],
            BusyButton(
              label: l10n.signInButton,
              busy: _busy,
              onPressed: _submit,
            ),
            const VizoGap(VizoSpacing.lg),
            const SocialSignInButtons(),
            const VizoGap(VizoSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(l10n.noAccountQuestion),
                TextButton(
                  onPressed: () => context.push(AppRoutes.signUp),
                  child: Text(l10n.createAccount),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
