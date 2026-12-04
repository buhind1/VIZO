import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_ui/vizo_ui.dart';

/// Maps the `icon` column of `public.categories` to a Material icon.
IconData categoryIcon(String? name) => switch (name) {
      'favorite' => Icons.favorite_outline,
      'child_care' => Icons.child_care,
      'inventory_2' => Icons.inventory_2_outlined,
      'restaurant' => Icons.restaurant,
      'checkroom' => Icons.checkroom,
      'portrait' => Icons.portrait,
      'celebration' => Icons.celebration_outlined,
      _ => Icons.photo_camera_outlined,
    };

class CategoryCard extends StatelessWidget {
  const CategoryCard({required this.category, this.onTap, super.key});

  final PhotoCategory category;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.all(VizoSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(
                categoryIcon(category.icon),
                color: theme.colorScheme.secondary,
                size: 32,
              ),
              Text(
                category.name.resolve(languageCode),
                style: theme.textTheme.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
