/// A piece of content stored in both Arabic and English
/// (for example the `name_ar` / `name_en` columns in the database).
class LocalizedText {
  const LocalizedText({required this.ar, required this.en});

  factory LocalizedText.fromColumns(
    Map<String, dynamic> json,
    String column,
  ) {
    return LocalizedText(
      ar: json['${column}_ar'] as String,
      en: json['${column}_en'] as String,
    );
  }

  final String ar;
  final String en;

  /// Arabic is the default; English is used only when explicitly requested.
  String resolve(String languageCode) => languageCode == 'en' ? en : ar;

  @override
  bool operator ==(Object other) =>
      other is LocalizedText && other.ar == ar && other.en == en;

  @override
  int get hashCode => Object.hash(ar, en);

  @override
  String toString() => 'LocalizedText(ar: $ar, en: $en)';
}
