import 'package:material_ui/material_ui.dart';
import 'package:vizo_ui/vizo_ui.dart';

/// A borderless settings-style row: icon, label, optional value, chevron.
class PlainRow extends StatelessWidget {
  const PlainRow({
    required this.icon,
    required this.label,
    this.value,
    this.subtitle,
    this.valueColor,
    this.onTap,
    this.danger = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final String? value;
  final String? subtitle;
  final Color? valueColor;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = danger ? theme.colorScheme.error : theme.colorScheme.onSurface;

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: VizoSpacing.lg,
            vertical: VizoSpacing.xs,
          ),
          child: Row(
            children: [
              Icon(icon, size: 22, color: color),
              const VizoGap(VizoSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.bodyLarge?.copyWith(color: color),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (value != null) ...[
                Text(
                  value!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: valueColor ?? theme.colorScheme.onSurfaceVariant,
                    fontWeight:
                        valueColor == null ? FontWeight.w400 : FontWeight.w600,
                  ),
                ),
                const VizoGap(VizoSpacing.xs),
              ],
              if (!danger)
                Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small grey heading above a group of [PlainRow]s.
class PlainSectionTitle extends StatelessWidget {
  const PlainSectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        VizoSpacing.lg,
        VizoSpacing.md,
        VizoSpacing.lg,
        VizoSpacing.xxs,
      ),
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Thin divider inset from the page edges.
class PlainDivider extends StatelessWidget {
  const PlainDivider({this.inset = VizoSpacing.lg, super.key});

  final double inset;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: inset,
        vertical: VizoSpacing.xs,
      ),
      child: const Divider(),
    );
  }
}
