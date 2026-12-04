import 'localized_text.dart';

/// One of the seven emirates (table `public.emirates`).
class Emirate {
  const Emirate({
    required this.code,
    required this.name,
    required this.sortOrder,
  });

  factory Emirate.fromJson(Map<String, dynamic> json) {
    return Emirate(
      code: json['code'] as String,
      name: LocalizedText.fromColumns(json, 'name'),
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
    );
  }

  /// Three-letter code, e.g. `DXB`.
  final String code;
  final LocalizedText name;
  final int sortOrder;

  @override
  bool operator ==(Object other) =>
      other is Emirate &&
      other.code == code &&
      other.name == name &&
      other.sortOrder == sortOrder;

  @override
  int get hashCode => Object.hash(code, name, sortOrder);
}
