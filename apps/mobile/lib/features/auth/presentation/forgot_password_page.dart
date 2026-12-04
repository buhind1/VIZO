import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../application/auth_providers.dart';
import '../data/auth_repository.dart';
import '../data/demo_backend.dart';
import 'auth_messages.dart';
import 'auth_widgets.dart';
import 'verify_code_page.dart';

/// Forgotten password: email a 6-digit code, then choose a new password.
class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode() => _run(() async {
        await ref
            .read(authRepositoryProvider)
            .sendPasswordResetCode(_email.text);
        if (mounted) setState(() => _codeSent = true);
      });

  Future<void> _reset() => _run(() async {
        await ref.read(authRepositoryProvider).resetPassword(
              email: _email.text,
              code: _code.text,
              newPassword: _password.text,
            );
        if (mounted) await goAfterSignIn(context, ref);
      });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDemo = ref.watch(isDemoModeProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.forgotPasswordTitle)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(VizoSpacing.lg),
        children: [
          Text(
            _codeSent
                ? l10n.resetCodeSent(normalizeEmail(_email.text))
                : l10n.forgotPasswordHelp,
            style: theme.textTheme.bodyLarge,
          ),
          const VizoGap(VizoSpacing.lg),
          if (!_codeSent) ...[
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textDirection: TextDirection.ltr,
              autofillHints: const [AutofillHints.email],
              decoration: InputDecoration(
                labelText: l10n.emailLabel,
                prefixIcon: const Icon(Icons.mail_outline),
                errorText: _error,
              ),
            ),
            const VizoGap(VizoSpacing.lg),
            BusyButton(
              label: l10n.sendCode,
              busy: _busy,
              onPressed: _sendCode,
            ),
          ] else ...[
            if (isDemo) ...[
              DemoHint(text: l10n.demoCodeHint(DemoBackend.demoCode)),
              const VizoGap(VizoSpacing.md),
            ],
            CodeField(controller: _code),
            const VizoGap(VizoSpacing.md),
            PasswordField(
              controller: _password,
              label: l10n.newPasswordLabel,
              helperText: l10n.passwordRule(minPasswordLength),
              isNew: true,
            ),
            if (_error != null) ...[
              const VizoGap(VizoSpacing.sm),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
            const VizoGap(VizoSpacing.lg),
            BusyButton(
              label: l10n.saveNewPassword,
              busy: _busy,
              onPressed: _reset,
            ),
          ],
        ],
      ),
    );
  }
}
