import 'localized_text.dart';

/// A photography category such as weddings or products
/// (table `public.categories`).
class PhotoCategory {
  const PhotoCategory({
    required this.id,
    required this.slug,
    required this.name,
    required this.sortOrder,
    this.icon,
    this.isActive = true,
  });

  factory PhotoCategory.fromJson(Map<String, dynamic> json) {
    return PhotoCategory(
      id: (json['id'] as num).toInt(),
      slug: json['slug'] as String,
      name: LocalizedText.fromColumns(json, 'name'),
      icon: json['icon'] as String?,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  final int id;
  final String slug;
  final LocalizedText name;
  final String? icon;
  final int sortOrder;
  final bool isActive;

  @override
  bool operator ==(Object other) =>
      other is PhotoCategory &&
      other.id == id &&
      other.slug == slug &&
      other.name == name &&
      other.icon == icon &&
      other.sortOrder == sortOrder &&
      other.isActive == isActive;

  @override
  int get hashCode => Object.hash(id, slug, name, icon, sortOrder, isActive);
}
