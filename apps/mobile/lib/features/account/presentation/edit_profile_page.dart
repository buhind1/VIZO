import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../auth/application/auth_providers.dart';

final _phonePattern = RegExp(r'^\+[1-9][0-9]{7,14}$');

class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  bool _busy = false;
  String? _nameError;
  String? _phoneError;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(myProfileProvider).value;
    _name = TextEditingController(text: profile?.fullName ?? '');
    _phone = TextEditingController(text: profile?.phone ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final name = _name.text.trim();
    final phone = _phone.text.replaceAll(' ', '').trim();
    setState(() {
      _nameError = name.length < 2 ? l10n.errorNameRequired : null;
      _phoneError = phone.isNotEmpty && !_phonePattern.hasMatch(phone)
          ? l10n.errorInvalidPhone
          : null;
    });
    if (_nameError != null || _phoneError != null) return;

    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(profileRepositoryProvider)
          .updateMyProfile(fullName: name, phone: phone);
      ref.invalidate(myProfileProvider);
      messenger.showSnackBar(SnackBar(content: Text(l10n.saved)));
      if (mounted) context.pop();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.editProfile)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(VizoSpacing.lg),
        children: [
          TextField(
            controller: _name,
            autofillHints: const [AutofillHints.name],
            decoration: InputDecoration(
              labelText: l10n.nameLabel,
              errorText: _nameError,
            ),
          ),
          const VizoGap(VizoSpacing.md),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            autofillHints: const [AutofillHints.telephoneNumber],
            decoration: InputDecoration(
              labelText: l10n.phoneLabel,
              hintText: '+9715XXXXXXXX',
              errorText: _phoneError,
            ),
          ),
          const VizoGap(VizoSpacing.xl),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: _busy
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : Text(l10n.save),
          ),
        ],
      ),
    );
  }
}
