import 'package:material_ui/material_ui.dart';

import '../tokens.dart';
import 'vizo_gap.dart';

/// Centred icon + title + message, used for empty lists and screens that
/// are not built yet.
class VizoEmptyState extends StatelessWidget {
  const VizoEmptyState({
    required this.icon,
    required this.title,
    this.message,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(VizoSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.secondary),
            const VizoGap(VizoSpacing.md),
            Text(
              title,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const VizoGap(VizoSpacing.xs),
              Text(
                message!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[
              const VizoGap(VizoSpacing.lg),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
