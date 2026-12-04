import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../application/auth_providers.dart';
import '../data/demo_backend.dart';
import 'auth_messages.dart';
import 'auth_widgets.dart';

/// The 6-digit code that confirms a new account's email address.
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
          .confirmSignUp(email: widget.email, code: _code.text);
      if (mounted) await goAfterSignIn(context, ref);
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
      await ref.read(authRepositoryProvider).resendSignUpCode(widget.email);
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
            DemoHint(text: l10n.demoCodeHint(DemoBackend.demoCode)),
          ],
          const VizoGap(VizoSpacing.lg),
          CodeField(
            controller: _code,
            errorText: _error,
            onSubmitted: (_) => _busy ? null : _verify(),
          ),
          const VizoGap(VizoSpacing.lg),
          BusyButton(
            label: l10n.verifyButton,
            busy: _busy,
            onPressed: _verify,
          ),
          const VizoGap(VizoSpacing.sm),
          TextButton(onPressed: _resend, child: Text(l10n.resendCode)),
        ],
      ),
    );
  }
}

/// Shown only in demo mode, with the code that always works.
class DemoHint extends StatelessWidget {
  const DemoHint({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(VizoRadii.md),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(VizoSpacing.sm),
        child: Text(text),
      ),
    );
  }
}

/// A 6-digit code field.
class CodeField extends StatelessWidget {
  const CodeField({
    required this.controller,
    this.errorText,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final String? errorText;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      autofillHints: const [AutofillHints.oneTimeCode],
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(6),
      ],
      style: Theme.of(context)
          .textTheme
          .headlineSmall
          ?.copyWith(letterSpacing: 8),
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: AppLocalizations.of(context).codeLabel,
        errorText: errorText,
      ),
    );
  }
}
