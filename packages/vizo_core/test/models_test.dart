import 'package:flutter_test/flutter_test.dart';
import 'package:vizo_core/vizo_core.dart';

void main() {
  group('LocalizedText', () {
    const text = LocalizedText(ar: 'أعراس', en: 'Weddings');

    test('defaults to Arabic', () {
      expect(text.resolve('ar'), 'أعراس');
      expect(text.resolve('fr'), 'أعراس');
    });

    test('returns English when asked', () {
      expect(text.resolve('en'), 'Weddings');
    });
  });

  test('Emirate.fromJson reads database columns', () {
    final emirate = Emirate.fromJson(const {
      'code': 'DXB',
      'name_ar': 'دبي',
      'name_en': 'Dubai',
      'sort_order': 2,
    });

    expect(
      emirate,
      const Emirate(
        code: 'DXB',
        name: LocalizedText(ar: 'دبي', en: 'Dubai'),
        sortOrder: 2,
      ),
    );
  });

  test('PhotoCategory.fromJson reads database columns', () {
    final category = PhotoCategory.fromJson(const {
      'id': 1,
      'slug': 'weddings',
      'name_ar': 'أعراس',
      'name_en': 'Weddings',
      'icon': 'favorite',
      'sort_order': 1,
      'is_active': true,
    });

    expect(category.slug, 'weddings');
    expect(category.name.resolve('en'), 'Weddings');
    expect(category.isActive, isTrue);
  });

  test('unknown enum values fall back safely', () {
    expect(UserRole.fromName('superuser'), UserRole.client);
    expect(BookingMode.fromName(null), BookingMode.request);
    expect(AppEnvironment.parse('prod'), AppEnvironment.prod);
    expect(AppEnvironment.parse('???'), AppEnvironment.dev);
  });

  test('InMemorySettingsStorage stores and removes values', () async {
    final storage = InMemorySettingsStorage({'locale': 'ar'});
    expect(storage.getString('locale'), 'ar');

    await storage.setString('locale', 'en');
    expect(storage.getString('locale'), 'en');

    await storage.remove('locale');
    expect(storage.getString('locale'), isNull);
  });

  test('UserProfile reads profiles rows and knows when onboarding is due',
      () {
    final profile = UserProfile.fromJson(const {
      'id': 'u1',
      'role': 'client',
      'full_name': null,
      'locale': 'ar',
    });
    expect(profile.role, UserRole.client);
    expect(profile.needsOnboarding, isTrue);

    final named = profile.copyWith(
      fullName: 'مريم',
      role: UserRole.photographer,
    );
    expect(named.needsOnboarding, isFalse);
    expect(named.isPhotographer, isTrue);
  });

  group('money', () {
    test('parses AED amounts, including Arabic digits', () {
      expect(parseAedToFils('450'), 45000);
      expect(parseAedToFils('450.5'), 45050);
      expect(parseAedToFils('١٢٠'), 12000);
      expect(parseAedToFils('1,200'), 120000);
      expect(parseAedToFils('abc'), isNull);
      expect(parseAedToFils('-5'), isNull);
    });

    test('formats fils as AED', () {
      expect(formatFilsAsAed(45000), '450');
      expect(formatFilsAsAed(45050), '450.50');
    });
  });

  test('a profile can go public only with categories, areas and a package',
      () {
    expect(
      missingForPublish(
        categoryCount: 0,
        serviceAreaCount: 1,
        activePackageCount: 0,
      ),
      {PublishRequirement.categories, PublishRequirement.activePackage},
    );
    expect(
      missingForPublish(
        categoryCount: 2,
        serviceAreaCount: 1,
        activePackageCount: 1,
      ),
      isEmpty,
    );
  });

  test('PhotographerProfile round-trips the editable columns', () {
    final profile = PhotographerProfile.fromJson(const {
      'id': 'p1',
      'display_name': 'استوديو',
      'booking_mode': 'instant',
      'buffer_minutes': 45,
      'verification': 'verified',
      'rating_avg': 4.8,
    });
    expect(profile.bookingMode, BookingMode.instant);
    expect(profile.verification, VerificationStatus.verified);
    final json = profile.copyWith(bio: '  ').toUpdateJson();
    expect(json['bio'], isNull);
    expect(json['booking_mode'], 'instant');
    expect(json.containsKey('verification'), isFalse);
  });

  test('social providers are read from a comma-separated list', () {
    expect(AppConfig.parseProviders(''), isEmpty);
    expect(AppConfig.parseProviders('Google, apple,'), {'google', 'apple'});
  });

  group('dayTone', () {
    final today = DateTime(2026, 12, 5);
    DayAvailability day(int d, int available, {bool closed = false}) =>
        DayAvailability(
          day: DateTime(2026, 12, d),
          capacity: 3,
          available: available,
          closed: closed,
        );

    test('follows the colour rules', () {
      expect(dayTone(day(4, 3), today), DayTone.past);
      expect(dayTone(day(6, 3, closed: true), today), DayTone.closed);
      expect(dayTone(day(6, 0), today), DayTone.full);
      expect(dayTone(day(6, 1), today), DayTone.last);
      expect(dayTone(day(6, 2), today), DayTone.some);
      expect(dayTone(day(5, 3), today), DayTone.allFree);
      expect(day(6, 1).booked, 2);
    });

    test('reads the database row', () {
      final d = DayAvailability.fromJson(const {
        'day': '2026-12-20',
        'capacity': 8,
        'available': 3,
        'closed': false,
      });
      expect(d.day, DateTime(2026, 12, 20));
      expect(d.booked, 5);
    });
  });

  test('team size and specialty round-trip through JSON', () {
    final p = PhotographerProfile.fromJson(const {
      'id': 'x',
      'display_name': 'استوديو',
      'team_size': 4,
      'specialty_category_id': 1,
    });
    expect(p.teamSize, 4);
    expect(p.worksAlone, isFalse);
    expect(p.toUpdateJson()['team_size'], 4);
    expect(p.copyWith(specialtyCategoryId: null).specialtyCategoryId, isNull);
    expect(p.copyWith(teamSize: 2).specialtyCategoryId, 1);
  });

  test('recurring holidays', () {
    final friday = PhotographerProfile.fromJson(const {
      'id': 'x',
      'display_name': 'استوديو',
      'holiday_mode': 'weekly',
      'holiday_days': [5],
    });
    expect(friday.isHoliday(DateTime(2026, 12, 11)), isTrue); // a Friday
    expect(friday.isHoliday(DateTime(2026, 12, 12)), isFalse);
    expect(friday.toUpdateJson()['holiday_mode'], 'weekly');

    final monthly = friday.copyWith(
      holidayMode: HolidayMode.monthly,
      holidayDays: [1, 15],
    );
    expect(monthly.isHoliday(DateTime(2027, 1, 15)), isTrue);
    expect(monthly.isHoliday(DateTime(2027, 1, 16)), isFalse);
    expect(
      dayTone(
        DayAvailability(
          day: DateTime(2026, 12, 11),
          capacity: 1,
          available: 1,
          holiday: true,
        ),
        DateTime(2026, 12, 5),
      ),
      DayTone.holiday,
    );
  });

  group('discovery', () {
    test('search filters build the RPC parameters', () {
      final f = const SearchFilters(query: ' لمسة ').copyWith(
        categoryId: 1,
        emirates: {'DXB'},
        date: DateTime(2026, 12, 20),
        sort: SearchSort.price,
      );
      final p = f.toRpc(limit: 10, offset: 20);
      expect(p['p_query'], 'لمسة');
      expect(p['p_emirates'], ['DXB']);
      expect(p['p_date'], '2026-12-20');
      expect(p['p_sort'], 'price');
      expect(p['p_offset'], 20);
      expect(f.activeCount, 3);
      expect(f.copyWith(date: null).date, isNull);
      expect(f, f.copyWith());
    });

    test('results read the database rows', () {
      final s = PhotographerSummary.fromJson(const {
        'photographer_id': 'p',
        'display_name': 'استوديو لمسة',
        'rating_avg': 4.9,
        'rating_count': 32,
        'min_price_fils': 90000,
        'team_size': 3,
        'booking_mode': 'instant',
        'available': 2,
        'covers': ['p/a.jpg'],
      });
      expect(s.instant, isTrue);
      expect(s.available, 2);
      expect(s.covers.single, 'p/a.jpg');
      final i = FeedItem.fromJson(const {
        'item_id': 'i',
        'storage_path': 'p/a.jpg',
        'photographer_id': 'p',
        'display_name': 'استوديو لمسة',
        'rating_avg': 0,
        'rating_count': 0,
      });
      expect(i.minPriceFils, isNull);
      expect(SearchSort.fromName('nope'), SearchSort.best);
    });
  });
}
