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
}
