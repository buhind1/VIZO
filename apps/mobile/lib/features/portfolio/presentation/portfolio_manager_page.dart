import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/layout.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../application/portfolio_providers.dart';
import '../data/portfolio_repository.dart';
import 'work_thumb.dart';

/// Where a photographer adds and removes their photos and short clips.
class PortfolioManagerPage extends ConsumerStatefulWidget {
  const PortfolioManagerPage({super.key});

  @override
  ConsumerState<PortfolioManagerPage> createState() =>
      _PortfolioManagerPageState();
}

class _PortfolioManagerPageState extends ConsumerState<PortfolioManagerPage> {
  int _done = 0;
  int _total = 0;

  bool _uploadingClip = false;

  bool get _uploading => _total > 0 || _uploadingClip;

  Future<void> _addPhotos(int currentCount) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final room = maxPortfolioItems - currentCount;
    if (room <= 0) return;

    final picked =
        await ref.read(imagePickerProvider).pickImages(limit: room);
    if (picked.isEmpty || !mounted) return;

    setState(() {
      _done = 0;
      _total = picked.length;
    });
    var failed = 0;
    final repo = ref.read(portfolioRepositoryProvider);
    for (final image in picked) {
      try {
        await repo.addToMyPortfolio(image);
      } catch (_) {
        failed++;
      }
      if (mounted) setState(() => _done++);
    }
    ref.invalidate(myPortfolioProvider);
    if (mounted) setState(() => _total = 0);
    if (failed > 0) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.uploadFailed)));
    }
  }

  Future<void> _addClip() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));

    final PickedVideo? picked;
    try {
      picked = await ref.read(videoPickerProvider).pickVideo();
    } on VideoRejected catch (e) {
      say(switch (e.problem) {
        VideoProblem.tooLong => l10n.clipTooLong,
        VideoProblem.tooLarge => l10n.clipTooLarge,
        VideoProblem.unreadable => l10n.clipUnreadable,
      });
      return;
    } catch (_) {
      say(l10n.clipUnreadable);
      return;
    }
    if (picked == null || !mounted) return;

    setState(() => _uploadingClip = true);
    try {
      await ref.read(portfolioRepositoryProvider).addVideoToMyPortfolio(picked);
      ref.invalidate(myPortfolioProvider);
    } catch (_) {
      say(l10n.clipUploadFailed);
    }
    if (mounted) setState(() => _uploadingClip = false);
  }

  Future<void> _confirmDelete(PortfolioItem item) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          item.isVideo ? l10n.deleteClipConfirm : l10n.deletePhotoConfirm,
        ),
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
    if (confirmed != true) return;
    try {
      await ref.read(portfolioRepositoryProvider).deleteFromMyPortfolio(item);
      ref.invalidate(myPortfolioProvider);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items =
        ref.watch(myPortfolioProvider).value ?? const <PortfolioItem>[];
    final clips = items.where((i) => i.isVideo).length;
    final photos = items.length - clips;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.sectionPortfolio),
        bottom: _uploading
            ? PreferredSize(
                preferredSize: const Size.fromHeight(28),
                child: Column(
                  children: [
                    Text(
                      _uploadingClip
                          ? l10n.uploadingClip
                          : l10n.uploadingProgress(_done, _total),
                      style: const TextStyle(fontSize: 12),
                    ),
                    const VizoGap(VizoSpacing.xxs),
                    LinearProgressIndicator(
                      value: _total == 0 ? null : _done / _total,
                    ),
                  ],
                ),
              )
            : null,
      ),
      floatingActionButton: _uploading
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (clips < maxPortfolioVideos)
                  FloatingActionButton.extended(
                    heroTag: 'add-clip',
                    onPressed: _addClip,
                    backgroundColor: VizoColors.charcoal,
                    foregroundColor: Colors.white,
                    icon: const Icon(Icons.video_call_outlined),
                    label: Text(l10n.addClip),
                  ),
                if (photos < maxPortfolioItems) ...[
                  const VizoGap(VizoSpacing.sm),
                  FloatingActionButton.extended(
                    heroTag: 'add-photos',
                    onPressed: () => _addPhotos(photos),
                    backgroundColor: VizoColors.orange,
                    foregroundColor: VizoColors.text,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(l10n.addPhotos),
                  ),
                ],
              ],
            ),
      body: items.isEmpty
          ? VizoEmptyState(
              icon: Icons.photo_library_outlined,
              title: l10n.portfolioEmpty,
              message: l10n.portfolioEmptyMessage,
            )
          : CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    VizoSpacing.md,
                    VizoSpacing.md,
                    VizoSpacing.md,
                    VizoSpacing.xs,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.portfolioCount(photos, maxPortfolioItems),
                          style: TextStyle(color: muted),
                        ),
                        Text(
                          l10n.clipsUsed(clips, maxPortfolioVideos),
                          style: TextStyle(color: muted),
                        ),
                        Text(
                          l10n.clipRules,
                          style: TextStyle(fontSize: 12.5, color: muted),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    VizoSpacing.md,
                    0,
                    VizoSpacing.md,
                    bottomClearance(context, extra: 168),
                  ),
                  sliver: SliverGrid.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 6,
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, i) => ClipRRect(
                      borderRadius: BorderRadius.circular(VizoRadii.sm),
                      child: WorkThumb(
                        item: items[i],
                        semanticLabel: items[i].isVideo
                            ? l10n.deleteClipConfirm
                            : l10n.deletePhotoConfirm,
                        onTap: () => _confirmDelete(items[i]),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
