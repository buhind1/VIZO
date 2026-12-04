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
}
