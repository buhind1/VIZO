import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../l10n/app_localizations.dart';
import '../application/auth_providers.dart';
import '../data/demo_backend.dart';
import 'auth_messages.dart';

/// Step 2 of sign-in: the 6-digit code from the email.
class VerifyCodePage extends ConsumerStatefulWidget {
  const VerifyCodePage({required this.email, super.key});

  final String email;

  @override
  ConsumerState<VerifyCodePage> createState() => _VerifyCodePageState();
}

class _VerifyCodePageState extends ConsumerState<VerifyCodePage> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .verifyEmailCode(email: widget.email, code: _code.text);
      final profile =
          await ref.read(profileRepositoryProvider).fetchMyProfile();
      ref.invalidate(myProfileProvider);
      if (!mounted) return;
      context.go(
        profile == null || profile.needsOnboarding
            ? AppRoutes.onboarding
            : AppRoutes.account,
      );
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(authRepositoryProvider).sendEmailCode(widget.email);
      messenger.showSnackBar(SnackBar(content: Text(l10n.codeResent)));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(authErrorMessage(l10n, e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDemo = ref.watch(isDemoModeProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.verifyTitle)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(VizoSpacing.lg),
        children: [
          Text(
            l10n.verifySubtitle(widget.email),
            style: theme.textTheme.bodyLarge,
          ),
          if (isDemo) ...[
            const VizoGap(VizoSpacing.sm),
            DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(VizoRadii.md),
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.all(VizoSpacing.sm),
                child: Text(l10n.demoCodeHint(DemoBackend.demoCode)),
              ),
            ),
          ],
          const VizoGap(VizoSpacing.lg),
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            style: theme.textTheme.headlineSmall?.copyWith(letterSpacing: 8),
            onSubmitted: (_) => _busy ? null : _verify(),
            decoration: InputDecoration(
              labelText: l10n.codeLabel,
              errorText: _error,
            ),
          ),
          const VizoGap(VizoSpacing.lg),
          FilledButton(
            onPressed: _busy ? null : _verify,
            child: _busy
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : Text(l10n.verifyButton),
          ),
          const VizoGap(VizoSpacing.sm),
          TextButton(onPressed: _resend, child: Text(l10n.resendCode)),
        ],
      ),
    );
  }
}
