/// One photo in the explore feed, with what the card shows about its
/// photographer (`public.explore_feed`).
class FeedItem {
  const FeedItem({
    required this.itemId,
    required this.storagePath,
    required this.photographerId,
    required this.displayName,
    this.caption,
    this.specialtyCategoryId,
    this.baseEmirate,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.minPriceFils,
  });

  factory FeedItem.fromJson(Map<String, dynamic> json) => FeedItem(
        itemId: json['item_id'] as String,
        storagePath: json['storage_path'] as String,
        caption: json['caption'] as String?,
        photographerId: json['photographer_id'] as String,
        displayName: json['display_name'] as String,
        specialtyCategoryId: (json['specialty_category_id'] as num?)?.toInt(),
        baseEmirate: json['base_emirate'] as String?,
        ratingAvg: (json['rating_avg'] as num?)?.toDouble() ?? 0,
        ratingCount: (json['rating_count'] as num?)?.toInt() ?? 0,
        minPriceFils: (json['min_price_fils'] as num?)?.toInt(),
      );

  final String itemId;
  final String storagePath;
  final String? caption;
  final String photographerId;
  final String displayName;
  final int? specialtyCategoryId;
  final String? baseEmirate;
  final double ratingAvg;
  final int ratingCount;
  final int? minPriceFils;
}

/// A photographer in search results or favourites
/// (`public.search_photographers`).
class PhotographerSummary {
  const PhotographerSummary({
    required this.id,
    required this.displayName,
    this.specialtyCategoryId,
    this.baseEmirate,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.minPriceFils,
    this.teamSize = 1,
    this.instant = false,
    this.available,
    this.covers = const [],
  });

  factory PhotographerSummary.fromJson(Map<String, dynamic> json) =>
      PhotographerSummary(
        id: json['photographer_id'] as String,
        displayName: json['display_name'] as String,
        specialtyCategoryId: (json['specialty_category_id'] as num?)?.toInt(),
        baseEmirate: json['base_emirate'] as String?,
        ratingAvg: (json['rating_avg'] as num?)?.toDouble() ?? 0,
        ratingCount: (json['rating_count'] as num?)?.toInt() ?? 0,
        minPriceFils: (json['min_price_fils'] as num?)?.toInt(),
        teamSize: (json['team_size'] as num?)?.toInt() ?? 1,
        instant: json['booking_mode'] == 'instant',
        available: (json['available'] as num?)?.toInt(),
        covers: [
          for (final c in json['covers'] as List<dynamic>? ?? const [])
            c as String,
        ],
      );

  final String id;
  final String displayName;
  final int? specialtyCategoryId;
  final String? baseEmirate;
  final double ratingAvg;
  final int ratingCount;
  final int? minPriceFils;
  final int teamSize;
  final bool instant;

  /// Photographers free on the searched date; null when no date was given.
  final int? available;

  /// Up to three portfolio paths.
  final List<String> covers;
}

enum SearchSort {
  best,
  rating,
  price,
  newest;

  static SearchSort fromName(String? name) => SearchSort.values.firstWhere(
        (s) => s.name == name,
        orElse: () => SearchSort.best,
      );
}

/// What the client asked for on the search page.
class SearchFilters {
  const SearchFilters({
    this.query = '',
    this.categoryId,
    this.emirates = const {},
    this.date,
    this.minPriceFils,
    this.maxPriceFils,
    this.instantOnly = false,
    this.sort = SearchSort.best,
  });

  final String query;
  final int? categoryId;
  final Set<String> emirates;
  final DateTime? date;
  final int? minPriceFils;
  final int? maxPriceFils;
  final bool instantOnly;
  final SearchSort sort;

  /// Filters other than the text and the order, for the badge on the
  /// filter button.
  int get activeCount =>
      (categoryId == null ? 0 : 1) +
      (emirates.isEmpty ? 0 : 1) +
      (date == null ? 0 : 1) +
      (minPriceFils == null && maxPriceFils == null ? 0 : 1) +
      (instantOnly ? 1 : 0);

  static const _keep = Object();

  SearchFilters copyWith({
    String? query,
    Object? categoryId = _keep,
    Set<String>? emirates,
    Object? date = _keep,
    Object? minPriceFils = _keep,
    Object? maxPriceFils = _keep,
    bool? instantOnly,
    SearchSort? sort,
  }) =>
      SearchFilters(
        query: query ?? this.query,
        categoryId: identical(categoryId, _keep)
            ? this.categoryId
            : categoryId as int?,
        emirates: emirates ?? this.emirates,
        date: identical(date, _keep) ? this.date : date as DateTime?,
        minPriceFils: identical(minPriceFils, _keep)
            ? this.minPriceFils
            : minPriceFils as int?,
        maxPriceFils: identical(maxPriceFils, _keep)
            ? this.maxPriceFils
            : maxPriceFils as int?,
        instantOnly: instantOnly ?? this.instantOnly,
        sort: sort ?? this.sort,
      );

  /// Parameters for `public.search_photographers`.
  Map<String, dynamic> toRpc({int limit = 20, int offset = 0}) {
    String? date;
    if (this.date case final d?) {
      date =
          '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    }
    return {
      'p_query': query.trim().isEmpty ? null : query.trim(),
      'p_category': categoryId,
      'p_emirates': emirates.isEmpty ? null : emirates.toList(),
      'p_date': date,
      'p_min_price': minPriceFils,
      'p_max_price': maxPriceFils,
      'p_instant': instantOnly,
      'p_sort': sort.name,
      'p_limit': limit,
      'p_offset': offset,
    };
  }

  @override
  bool operator ==(Object other) =>
      other is SearchFilters &&
      other.query == query &&
      other.categoryId == categoryId &&
      other.emirates.length == emirates.length &&
      other.emirates.containsAll(emirates) &&
      other.date == date &&
      other.minPriceFils == minPriceFils &&
      other.maxPriceFils == maxPriceFils &&
      other.instantOnly == instantOnly &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(
        query,
        categoryId,
        Object.hashAllUnordered(emirates),
        date,
        minPriceFils,
        maxPriceFils,
        instantOnly,
        sort,
      );
}
