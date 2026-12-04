import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../l10n/app_localizations.dart';
import '../application/auth_providers.dart';

/// First sign-in: the person's name, and whether they book or photograph.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final _name = TextEditingController();
  bool _isPhotographer = false;
  bool _busy = false;
  String? _nameError;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    final l10n = AppLocalizations.of(context);
    final name = _name.text.trim();
    if (name.length < 2) {
      setState(() => _nameError = l10n.errorNameRequired);
      return;
    }
    setState(() {
      _busy = true;
      _nameError = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      final profiles = ref.read(profileRepositoryProvider);
      await profiles.updateMyProfile(fullName: name);
      if (_isPhotographer) await profiles.becomePhotographer(name);
      ref.invalidate(myProfileProvider);
      if (mounted) context.go(AppRoutes.account);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.onboardingTitle),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(VizoSpacing.lg),
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
            decoration: InputDecoration(
              labelText: l10n.nameLabel,
              prefixIcon: const Icon(Icons.person_outline),
              errorText: _nameError,
            ),
          ),
          const VizoGap(VizoSpacing.lg),
          Text(
            l10n.roleQuestion,
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const VizoGap(VizoSpacing.sm),
          _RoleOption(
            icon: Icons.search_rounded,
            title: l10n.roleClientTitle,
            body: l10n.roleClientBody,
            selected: !_isPhotographer,
            onTap: () => setState(() => _isPhotographer = false),
          ),
          const VizoGap(VizoSpacing.sm),
          _RoleOption(
            icon: Icons.photo_camera_outlined,
            title: l10n.rolePhotographerTitle,
            body: l10n.rolePhotographerBody,
            selected: _isPhotographer,
            onTap: () => setState(() => _isPhotographer = true),
          ),
          const VizoGap(VizoSpacing.xl),
          FilledButton(
            onPressed: _busy ? null : _continue,
            child: _busy
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : Text(l10n.continueButton),
          ),
        ],
      ),
    );
  }
}

class _RoleOption extends StatelessWidget {
  const _RoleOption({
    required this.icon,
    required this.title,
    required this.body,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected
            ? scheme.secondaryContainer
            : scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VizoRadii.lg),
          side: BorderSide(
            color: selected ? VizoColors.orange : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.all(VizoSpacing.md),
            child: Row(
              children: [
                Icon(icon, size: 28, color: scheme.onSurface),
                const VizoGap(VizoSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const VizoGap(2),
                      Text(
                        body,
                        style: TextStyle(
                          fontSize: 13,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: selected ? VizoColors.text : scheme.outline,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
