import 'booking_mode.dart';

/// Mirrors `public.verification_status`.
enum VerificationStatus {
  pending,
  verified,
  rejected;

  static VerificationStatus fromName(String? value) =>
      VerificationStatus.values.firstWhere(
        (s) => s.name == value,
        orElse: () => VerificationStatus.pending,
      );
}

/// A row of `public.photographer_profiles`.
class PhotographerProfile {
  const PhotographerProfile({
    required this.id,
    required this.displayName,
    this.bio,
    this.baseEmirate,
    this.yearsExperience,
    this.instagram,
    this.avatarPath,
    this.bookingMode = BookingMode.request,
    this.responseWindowHours = 24,
    this.minNoticeHours = 24,
    this.maxAdvanceDays = 180,
    this.bufferMinutes = 30,
    this.isPublished = false,
    this.verification = VerificationStatus.pending,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.teamSize = 1,
    this.specialtyCategoryId,
    this.holidayMode = HolidayMode.weekly,
    this.holidayDays = const [],
  });

  factory PhotographerProfile.fromJson(Map<String, dynamic> json) {
    return PhotographerProfile(
      id: json['id'] as String,
      displayName: json['display_name'] as String,
      bio: json['bio'] as String?,
      baseEmirate: json['base_emirate'] as String?,
      yearsExperience: (json['years_experience'] as num?)?.toInt(),
      instagram: json['instagram'] as String?,
      avatarPath: json['avatar_path'] as String?,
      bookingMode: BookingMode.fromName(json['booking_mode'] as String?),
      responseWindowHours: (json['response_window_hours'] as num?)?.toInt() ?? 24,
      minNoticeHours: (json['min_notice_hours'] as num?)?.toInt() ?? 24,
      maxAdvanceDays: (json['max_advance_days'] as num?)?.toInt() ?? 180,
      bufferMinutes: (json['buffer_minutes'] as num?)?.toInt() ?? 30,
      isPublished: json['is_published'] as bool? ?? false,
      verification:
          VerificationStatus.fromName(json['verification'] as String?),
      ratingAvg: (json['rating_avg'] as num?)?.toDouble() ?? 0,
      ratingCount: (json['rating_count'] as num?)?.toInt() ?? 0,
      teamSize: (json['team_size'] as num?)?.toInt() ?? 1,
      specialtyCategoryId: (json['specialty_category_id'] as num?)?.toInt(),
      holidayMode: HolidayMode.fromName(json['holiday_mode'] as String?),
      holidayDays: [
        for (final d in json['holiday_days'] as List<dynamic>? ?? const [])
          (d as num).toInt(),
      ]..sort(),
    );
  }

  final String id;
  final String displayName;
  final String? bio;
  final String? baseEmirate;
  final int? yearsExperience;
  final String? instagram;
  final String? avatarPath;
  final BookingMode bookingMode;
  final int responseWindowHours;
  final int minNoticeHours;
  final int maxAdvanceDays;
  final int bufferMinutes;
  final bool isPublished;
  final VerificationStatus verification;
  final double ratingAvg;
  final int ratingCount;

  /// Number of photographers; also the number of bookings accepted per day.
  final int teamSize;

  /// Main specialty, shown as a badge. Packages may be in any category.
  final int? specialtyCategoryId;

  bool get worksAlone => teamSize <= 1;

  /// Holidays repeat every week or every month.
  final HolidayMode holidayMode;

  /// Weekly: 0 = Sunday … 6 = Saturday. Monthly: 1–31.
  final List<int> holidayDays;

  /// Whether [day] is one of the recurring holidays.
  bool isHoliday(DateTime day) => holidayMode == HolidayMode.weekly
      ? holidayDays.contains(day.weekday % 7)
      : holidayDays.contains(day.day);

  /// The columns a photographer is allowed to change.
  Map<String, dynamic> toUpdateJson() => {
        'display_name': displayName.trim(),
        'bio': _blankToNull(bio),
        'base_emirate': baseEmirate,
        'years_experience': yearsExperience,
        'instagram': _blankToNull(instagram),
        'avatar_path': avatarPath,
        'booking_mode': bookingMode.name,
        'response_window_hours': responseWindowHours,
        'min_notice_hours': minNoticeHours,
        'max_advance_days': maxAdvanceDays,
        'buffer_minutes': bufferMinutes,
        'is_published': isPublished,
        'team_size': teamSize,
        'specialty_category_id': specialtyCategoryId,
        'holiday_mode': holidayMode.name,
        'holiday_days': holidayDays,
      };

  PhotographerProfile copyWith({
    String? displayName,
    String? bio,
    String? baseEmirate,
    int? yearsExperience,
    String? instagram,
    String? avatarPath,
    BookingMode? bookingMode,
    int? responseWindowHours,
    int? minNoticeHours,
    int? maxAdvanceDays,
    int? bufferMinutes,
    bool? isPublished,
    int? teamSize,
    Object? specialtyCategoryId = _keep,
    HolidayMode? holidayMode,
    List<int>? holidayDays,
  }) {
    return PhotographerProfile(
      id: id,
      displayName: displayName ?? this.displayName,
      bio: bio ?? this.bio,
      baseEmirate: baseEmirate ?? this.baseEmirate,
      yearsExperience: yearsExperience ?? this.yearsExperience,
      instagram: instagram ?? this.instagram,
      avatarPath: avatarPath ?? this.avatarPath,
      bookingMode: bookingMode ?? this.bookingMode,
      responseWindowHours: responseWindowHours ?? this.responseWindowHours,
      minNoticeHours: minNoticeHours ?? this.minNoticeHours,
      maxAdvanceDays: maxAdvanceDays ?? this.maxAdvanceDays,
      bufferMinutes: bufferMinutes ?? this.bufferMinutes,
      isPublished: isPublished ?? this.isPublished,
      verification: verification,
      ratingAvg: ratingAvg,
      ratingCount: ratingCount,
      teamSize: teamSize ?? this.teamSize,
      specialtyCategoryId: identical(specialtyCategoryId, _keep)
          ? this.specialtyCategoryId
          : specialtyCategoryId as int?,
      holidayMode: holidayMode ?? this.holidayMode,
      holidayDays: holidayDays ?? this.holidayDays,
    );
  }

  static const _keep = Object();

  static String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}

/// An emirate a photographer serves (`public.photographer_service_areas`).
class ServiceArea {
  const ServiceArea({required this.emirateCode, this.travelFeeFils = 0});

  factory ServiceArea.fromJson(Map<String, dynamic> json) => ServiceArea(
        emirateCode: json['emirate_code'] as String,
        travelFeeFils: (json['travel_fee_fils'] as num?)?.toInt() ?? 0,
      );

  final String emirateCode;
  final int travelFeeFils;

  @override
  bool operator ==(Object other) =>
      other is ServiceArea &&
      other.emirateCode == emirateCode &&
      other.travelFeeFils == travelFeeFils;

  @override
  int get hashCode => Object.hash(emirateCode, travelFeeFils);
}

/// A bookable package (`public.packages`). Prices are in fils.
class PhotoPackage {
  const PhotoPackage({
    required this.title,
    required this.priceFils,
    required this.durationMinutes,
    this.id,
    this.categoryId,
    this.description,
    this.photosCount,
    this.deliveryDays,
    this.isActive = true,
    this.sortOrder = 0,
  });

  factory PhotoPackage.fromJson(Map<String, dynamic> json) => PhotoPackage(
        id: json['id'] as String?,
        categoryId: (json['category_id'] as num?)?.toInt(),
        title: json['title'] as String,
        description: json['description'] as String?,
        priceFils: (json['price_fils'] as num).toInt(),
        durationMinutes: (json['duration_minutes'] as num).toInt(),
        photosCount: (json['photos_count'] as num?)?.toInt(),
        deliveryDays: (json['delivery_days'] as num?)?.toInt(),
        isActive: json['is_active'] as bool? ?? true,
        sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      );

  /// Null until saved.
  final String? id;
  final int? categoryId;
  final String title;
  final String? description;
  final int priceFils;
  final int durationMinutes;
  final int? photosCount;
  final int? deliveryDays;
  final bool isActive;
  final int sortOrder;

  Map<String, dynamic> toJson() => {
        'category_id': categoryId,
        'title': title.trim(),
        'description': (description?.trim().isEmpty ?? true)
            ? null
            : description!.trim(),
        'price_fils': priceFils,
        'duration_minutes': durationMinutes,
        'photos_count': photosCount,
        'delivery_days': deliveryDays,
        'is_active': isActive,
        'sort_order': sortOrder,
      };

  PhotoPackage withId(String newId) => PhotoPackage(
        id: newId,
        categoryId: categoryId,
        title: title,
        description: description,
        priceFils: priceFils,
        durationMinutes: durationMinutes,
        photosCount: photosCount,
        deliveryDays: deliveryDays,
        isActive: isActive,
        sortOrder: sortOrder,
      );
}

/// What a photographer still needs before their profile can go public.
enum HolidayMode {
  weekly,
  monthly;

  static HolidayMode fromName(String? name) =>
      name == 'monthly' ? HolidayMode.monthly : HolidayMode.weekly;
}

enum PublishRequirement { categories, serviceAreas, activePackage }

Set<PublishRequirement> missingForPublish({
  required int categoryCount,
  required int serviceAreaCount,
  required int activePackageCount,
}) =>
    {
      if (categoryCount == 0) PublishRequirement.categories,
      if (serviceAreaCount == 0) PublishRequirement.serviceAreas,
      if (activePackageCount == 0) PublishRequirement.activePackage,
    };

/// Converts a typed AED amount ("450", "450.5", "١٢٠") to fils.
/// Returns null when the text is not a valid non-negative amount.
int? parseAedToFils(String text) {
  const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
  var normalized = text.trim().replaceAll(',', '').replaceAll('٫', '.');
  for (var i = 0; i < arabicDigits.length; i++) {
    normalized = normalized.replaceAll(arabicDigits[i], '$i');
  }
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(normalized)) return null;
  return (double.parse(normalized) * 100).round();
}

/// "450" for 45000 fils, "450.50" for 45050.
String formatFilsAsAed(int fils) {
  final whole = fils ~/ 100;
  final rest = fils % 100;
  return rest == 0 ? '$whole' : '$whole.${rest.toString().padLeft(2, '0')}';
}

/// One photo or short clip in a photographer's portfolio
/// (`public.portfolio_items`). Photos live in the `portfolio` storage bucket
/// and clips in `portfolio-videos`, at [storagePath].
class PortfolioItem {
  const PortfolioItem({
    required this.id,
    required this.storagePath,
    this.categoryId,
    this.caption,
    this.sortOrder = 0,
    this.isVideo = false,
    this.durationSeconds,
  });

  factory PortfolioItem.fromJson(Map<String, dynamic> json) => PortfolioItem(
        id: json['id'] as String,
        storagePath: json['storage_path'] as String,
        categoryId: (json['category_id'] as num?)?.toInt(),
        caption: json['caption'] as String?,
        sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
        isVideo: json['media_type'] == 'video',
        durationSeconds: (json['duration_seconds'] as num?)?.toInt(),
      );

  final String id;
  final String storagePath;
  final int? categoryId;
  final String? caption;
  final int sortOrder;
  final bool isVideo;

  /// Length of a clip; null for photos.
  final int? durationSeconds;
}

/// Everything a client sees on a photographer's public page.
class PublicPhotographer {
  const PublicPhotographer({
    required this.profile,
    required this.categoryIds,
    required this.serviceAreas,
    required this.packages,
    required this.portfolio,
  });

  final PhotographerProfile profile;
  final Set<int> categoryIds;
  final List<ServiceArea> serviceAreas;

  /// Active packages only.
  final List<PhotoPackage> packages;
  final List<PortfolioItem> portfolio;
}
