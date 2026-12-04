import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_mobile/app/app.dart';
import 'package:vizo_mobile/core/providers.dart';
import 'package:vizo_mobile/features/catalog/presentation/category_icon.dart';
import 'package:vizo_mobile/features/explore/presentation/explore_page.dart';
import 'package:vizo_mobile/features/home/presentation/home_page.dart';
import 'package:vizo_mobile/features/notifications/presentation/notifications_page.dart';
import 'package:vizo_mobile/features/settings/application/app_settings_controller.dart';
import 'package:vizo_mobile/features/settings/presentation/settings_page.dart';

const _offlineConfig = AppConfig(
  environment: AppEnvironment.dev,
  supabaseUrl: '',
  supabasePublishableKey: '',
);

Widget _app(SettingsStorage storage) => ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(_offlineConfig),
        settingsStorageProvider.overrideWithValue(storage),
      ],
      child: const VizoApp(),
    );

TextDirection _directionOf(WidgetTester tester, Type pageType) =>
    Directionality.of(tester.element(find.byType(pageType)));

void main() {
  testWidgets('starts in Arabic, right-to-left, with all categories',
      (tester) async {
    await tester.pumpWidget(_app(InMemorySettingsStorage()));
    await tester.pumpAndSettle();

    expect(_directionOf(tester, HomePage), TextDirection.rtl);
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('وش تبي تصوّر اليوم؟'), findsOneWidget);
    expect(find.text('أعراس'), findsOneWidget);
    expect(find.text('مناسبات'), findsOneWidget);
  });

  testWidgets('switching to English flips the layout and is remembered',
      (tester) async {
    final storage = InMemorySettingsStorage();
    await tester.pumpWidget(_app(storage));
    await tester.pumpAndSettle();

    await tester.tap(find.text('حسابي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(_directionOf(tester, SettingsPage), TextDirection.ltr);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Account'), findsOneWidget);
    expect(storage.getString(SettingsKeys.locale), 'en');
  });

  testWidgets('a saved English preference is used on the next launch',
      (tester) async {
    final storage = InMemorySettingsStorage({SettingsKeys.locale: 'en'});
    await tester.pumpWidget(_app(storage));
    await tester.pumpAndSettle();

    expect(_directionOf(tester, HomePage), TextDirection.ltr);
    expect(find.text('What would you like to shoot today?'), findsOneWidget);
    expect(find.text('Weddings'), findsOneWidget);
  });

  testWidgets('home shows offers, featured photographers and a ring for weddings',
      (tester) async {
    await tester.pumpWidget(_app(InMemorySettingsStorage()));
    await tester.pumpAndSettle();

    expect(find.text('العروض'), findsOneWidget);
    expect(find.byType(WeddingRingIcon), findsWidgets);

    await tester.scrollUntilVisible(
      find.text('المصورون المميزون'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('المصورون المميزون'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('الأعلى تقييماً'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('كيف يعمل VIZO؟'), findsOneWidget);
  });

  testWidgets('tapping a category on home opens Explore filtered to it',
      (tester) async {
    await tester.pumpWidget(_app(InMemorySettingsStorage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('منتجات'));
    await tester.pumpAndSettle();

    expect(find.byType(ExplorePage), findsOneWidget);
    final chip = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'منتجات'),
    );
    expect(chip.selected, isTrue);
  });

  testWidgets('bottom navigation has Explore instead of Search',
      (tester) async {
    await tester.pumpWidget(_app(InMemorySettingsStorage()));
    await tester.pumpAndSettle();

    expect(find.text('الاكسبلور'), findsOneWidget);
    expect(find.text('البحث'), findsNothing);
  });

  testWidgets('explore filters the feed by category', (tester) async {
    await tester.pumpWidget(_app(InMemorySettingsStorage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('الاكسبلور'));
    await tester.pumpAndSettle();
    expect(find.byType(ExplorePage), findsOneWidget);
    // Weddings appear as a chip and as tiles at the top of the feed.
    expect(find.text('أعراس'), findsAtLeastNWidgets(2));

    await tester.tap(find.widgetWithText(ChoiceChip, 'منتجات'));
    await tester.pumpAndSettle();
    expect(find.text('أعراس'), findsOneWidget); // only the chip remains
    expect(find.text('منتجات'), findsAtLeastNWidgets(2));
  });

  testWidgets('the bell opens notifications with a messages section',
      (tester) async {
    await tester.pumpWidget(_app(InMemorySettingsStorage()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('الإشعارات'));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsPage), findsOneWidget);
    expect(find.text('لا توجد إشعارات'), findsOneWidget);

    await tester.tap(find.text('المحادثات'));
    await tester.pumpAndSettle();
    expect(find.text('لا توجد محادثات بعد'), findsOneWidget);
  });

  test('unsupported saved languages fall back to Arabic', () {
    final container = ProviderContainer(
      overrides: [
        settingsStorageProvider.overrideWithValue(
          InMemorySettingsStorage({SettingsKeys.locale: 'fr'}),
        ),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(appSettingsProvider).locale.languageCode, 'ar');
  });

  test('theme choice is saved', () async {
    final storage = InMemorySettingsStorage();
    final container = ProviderContainer(
      overrides: [settingsStorageProvider.overrideWithValue(storage)],
    );
    addTearDown(container.dispose);

    await container
        .read(appSettingsProvider.notifier)
        .setThemeMode(ThemeMode.dark);

    expect(container.read(appSettingsProvider).themeMode, ThemeMode.dark);
    expect(storage.getString(SettingsKeys.themeMode), 'dark');
  });
}
