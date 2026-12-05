import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_mobile/app/app.dart';
import 'package:vizo_mobile/core/providers.dart';

/// The app on the in-memory demo backend (no Supabase settings).
Widget demoApp({List<dynamic> overrides = const []}) => ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(
            environment: AppEnvironment.dev,
            supabaseUrl: '',
            supabasePublishableKey: '',
          ),
        ),
        settingsStorageProvider.overrideWithValue(InMemorySettingsStorage()),
        ...overrides.cast(),
      ],
      child: const VizoApp(),
    );

/// A tall phone-sized screen so whole forms are visible.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Finder field(String label) => find.widgetWithText(TextField, label);

/// From the Account tab: create an account with email + password, confirm
/// it with the demo code and finish onboarding.
Future<void> signUp(
  WidgetTester tester, {
  required String email,
  required String name,
  bool photographer = false,
  String password = 'secret123',
}) async {
  await tester.tap(find.text('حسابي'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('تسجيل الدخول أو إنشاء حساب'));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(TextButton, 'إنشاء حساب'));
  await tester.pumpAndSettle();

  await tester.enterText(field('البريد الإلكتروني'), email);
  await tester.enterText(field('كلمة المرور'), password);
  await tester.tap(find.widgetWithText(FilledButton, 'إنشاء حساب'));
  await tester.pumpAndSettle();

  await tester.enterText(find.byType(TextField), '123456');
  await tester.tap(find.text('تأكيد'));
  await tester.pumpAndSettle();

  await tester.enterText(find.byType(TextField), name);
  if (photographer) await tester.tap(find.text('أنا مصور'));
  await tester.tap(find.text('متابعة'));
  await tester.pumpAndSettle();
}

/// Lets queued snack bars finish.
Future<void> drainSnackBars(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }
}
