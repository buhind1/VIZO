import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_mobile/app/app.dart';
import 'package:vizo_mobile/core/providers.dart';
import 'package:vizo_mobile/features/home/presentation/home_page.dart';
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
