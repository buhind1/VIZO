import 'package:flutter/services.dart';
import '../../../core/layout.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../app/routes.dart';
import '../../../l10n/app_localizations.dart';
import '../../catalog/data/categories_repository.dart';
import '../application/photographer_providers.dart';
import 'editors.dart';
import 'formatting.dart';

class PackagesPage extends ConsumerWidget {
  const PackagesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.sectionPackages)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.dashboardPackageEditor),
        backgroundColor: VizoColors.orange,
        foregroundColor: VizoColors.text,
        icon: const Icon(Icons.add),
        label: Text(l10n.addPackage),
      ),
      body: whenLoaded(
        context,
        ref.watch(myPackagesProvider),
        (packages) => packages.isEmpty
            ? VizoEmptyState(
                icon: Icons.sell_outlined,
                title: l10n.packagesEmpty,
                message: l10n.packagesEmptyMessage,
              )
            : ListView.separated(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  VizoSpacing.md + 4,
                  VizoSpacing.md,
                  VizoSpacing.md + 4,
                  bottomClearance(context, extra: 96),
                ),
                itemCount: packages.length,
                separatorBuilder: (_, _) => const VizoGap(VizoSpacing.sm),
                itemBuilder: (context, i) {
                  final p = packages[i];
                  final details = [
                    formatMinutes(l10n, p.durationMinutes),
                    if (p.photosCount != null) l10n.photosCount(p.photosCount!),
                  ].join(' · ');
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      contentPadding: const EdgeInsetsDirectional.symmetric(
                        horizontal: VizoSpacing.md,
                        vertical: VizoSpacing.xs,
                      ),
                      title: Text(
                        p.title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        p.isActive ? details : '$details · ${l10n.packageInactive}',
                      ),
                      trailing: Text(
                        formatAed(l10n, p.priceFils),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onTap: () => context.push(
                        AppRoutes.dashboardPackageEditor,
                        extra: p,
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class PackageEditorPage extends ConsumerStatefulWidget {
  const PackageEditorPage({this.package, super.key});

  /// Null when adding a new package.
  final PhotoPackage? package;

  @override
  ConsumerState<PackageEditorPage> createState() => _PackageEditorPageState();
}

class _PackageEditorPageState extends ConsumerState<PackageEditorPage> {
  late final _title = TextEditingController(text: widget.package?.title ?? '');
  late final _price = TextEditingController(
    text: widget.package == null ? '' : formatFilsAsAed(widget.package!.priceFils),
  );
  late final _photos = TextEditingController(
    text: widget.package?.photosCount?.toString() ?? '',
  );
  late final _delivery = TextEditingController(
    text: widget.package?.deliveryDays?.toString() ?? '',
  );
  late final _description =
      TextEditingController(text: widget.package?.description ?? '');
  late int _duration = widget.package?.durationMinutes ?? 60;
  late int? _categoryId = widget.package?.categoryId;
  late bool _active = widget.package?.isActive ?? true;
  bool _busy = false;
  String? _titleError;
  String? _priceError;

  @override
  void dispose() {
    _title.dispose();
    _price.dispose();
    _photos.dispose();
    _delivery.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final price = parseAedToFils(_price.text);
    setState(() {
      _titleError = _title.text.trim().length < 2 ? l10n.errorTitleRequired : null;
      _priceError =
          (price == null || price < 100 || price > 100000000) ? l10n.errorPrice : null;
    });
    if (_titleError != null || _priceError != null) return;

    final photos = int.tryParse(_photos.text.trim());
    final delivery = int.tryParse(_delivery.text.trim());
    final package = PhotoPackage(
      id: widget.package?.id,
      categoryId: _categoryId,
      title: _title.text,
      description: _description.text,
      priceFils: price!,
      durationMinutes: _duration,
      photosCount: (photos == null || photos < 1) ? null : photos.clamp(1, 5000),
      deliveryDays: delivery?.clamp(0, 90),
      isActive: _active,
      sortOrder: widget.package?.sortOrder ?? 0,
    );

    setState(() => _busy = true);
    await saveAndClose(context, () async {
      await ref.read(photographerRepositoryProvider).savePackage(package);
      ref.invalidate(myPackagesProvider);
    });
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final id = widget.package?.id;
    if (id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deletePackageConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await saveAndClose(context, () async {
      await ref.read(photographerRepositoryProvider).deletePackage(id);
      ref.invalidate(myPackagesProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final isNew = widget.package == null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isNew ? l10n.addPackage : l10n.editPackage),
        actions: [
          if (!isNew)
            IconButton(
              tooltip: l10n.deletePackage,
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: ListView(
        padding: pageInsets(context),
        children: [
          TextField(
            controller: _title,
            decoration: InputDecoration(
              labelText: l10n.packageTitleLabel,
              errorText: _titleError,
            ),
          ),
          const VizoGap(VizoSpacing.md),
          TextField(
            controller: _price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.packagePriceLabel,
              errorText: _priceError,
            ),
          ),
          const VizoGap(VizoSpacing.md),
          if (categories.isNotEmpty)
            DropdownButtonFormField<int>(
              initialValue: _categoryId,
              decoration: InputDecoration(labelText: l10n.packageCategoryLabel),
              items: [
                for (final c in categories)
                  DropdownMenuItem(
                    value: c.id,
                    child: Text(c.name.resolve(languageCode)),
                  ),
              ],
              onChanged: (value) => setState(() => _categoryId = value),
            ),
          const VizoGap(VizoSpacing.md),
          DropdownButtonFormField<int>(
            initialValue: PhotographerOptions.packageDurations.contains(_duration)
                ? _duration
                : null,
            decoration: InputDecoration(labelText: l10n.packageDurationLabel),
            items: [
              for (final m in PhotographerOptions.packageDurations)
                DropdownMenuItem(value: m, child: Text(formatMinutes(l10n, m))),
            ],
            onChanged: (value) =>
                setState(() => _duration = value ?? _duration),
          ),
          const VizoGap(VizoSpacing.md),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _photos,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration:
                      InputDecoration(labelText: l10n.packagePhotosLabel),
                ),
              ),
              const VizoGap(VizoSpacing.sm),
              Expanded(
                child: TextField(
                  controller: _delivery,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration:
                      InputDecoration(labelText: l10n.packageDeliveryLabel),
                ),
              ),
            ],
          ),
          const VizoGap(VizoSpacing.md),
          TextField(
            controller: _description,
            minLines: 3,
            maxLines: 6,
            maxLength: 1000,
            decoration: InputDecoration(
              labelText: l10n.packageDescriptionLabel,
              alignLabelWithHint: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(VizoRadii.md),
              ),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.packageActiveLabel),
            value: _active,
            onChanged: (value) => setState(() => _active = value),
          ),
          const VizoGap(VizoSpacing.lg),
          SaveButton(busy: _busy, onPressed: _save),
        ],
      ),
    );
  }
}
