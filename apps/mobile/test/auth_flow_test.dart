import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_mobile/app/app.dart';
import 'package:vizo_mobile/core/providers.dart';
import 'package:vizo_mobile/features/auth/presentation/onboarding_page.dart';
import 'package:vizo_mobile/features/auth/presentation/sign_in_page.dart';
import 'package:vizo_mobile/features/auth/presentation/verify_code_page.dart';

/// Runs the app on the in-memory demo backend (no Supabase settings).
Widget _app() => ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(
            environment: AppEnvironment.dev,
            supabaseUrl: '',
            supabasePublishableKey: '',
          ),
        ),
        settingsStorageProvider.overrideWithValue(InMemorySettingsStorage()),
      ],
      child: const VizoApp(),
    );

Future<void> _signIn(
  WidgetTester tester, {
  required String email,
  required String name,
  required bool photographer,
}) async {
  await tester.tap(find.text('حسابي'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('تسجيل الدخول أو إنشاء حساب'));
  await tester.pumpAndSettle();

  await tester.enterText(find.byType(TextField), email);
  await tester.tap(find.text('أرسل الرمز'));
  await tester.pumpAndSettle();

  await tester.enterText(find.byType(TextField), '123456');
  await tester.tap(find.text('تأكيد'));
  await tester.pumpAndSettle();

  await tester.enterText(find.byType(TextField), name);
  if (photographer) await tester.tap(find.text('أنا مصور'));
  await tester.tap(find.text('متابعة'));
  await tester.pumpAndSettle();
}

/// A tall phone-sized screen so every account option is visible.
void _useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('sign up by email code as a photographer, then sign out',
      (tester) async {
    _useTallScreen(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('حسابي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تسجيل الدخول أو إنشاء حساب'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInPage), findsOneWidget);

    // A wrong email is rejected before anything is sent.
    await tester.enterText(find.byType(TextField), 'not-an-email');
    await tester.tap(find.text('أرسل الرمز'));
    await tester.pumpAndSettle();
    expect(find.text('اكتب بريداً إلكترونياً صحيحاً'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Maryam@Example.com');
    await tester.tap(find.text('أرسل الرمز'));
    await tester.pumpAndSettle();
    expect(find.byType(VerifyCodePage), findsOneWidget);
    expect(find.text('الوضع التجريبي: استخدم الرمز 123456'), findsOneWidget);

    // A wrong code shows an error.
    await tester.enterText(find.byType(TextField), '000000');
    await tester.tap(find.text('تأكيد'));
    await tester.pumpAndSettle();
    expect(find.text('الرمز غير صحيح أو انتهت صلاحيته'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '123456');
    await tester.tap(find.text('تأكيد'));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingPage), findsOneWidget);

    // The name is required.
    await tester.tap(find.text('متابعة'));
    await tester.pumpAndSettle();
    expect(find.text('اكتب اسمك'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'مريم');
    await tester.tap(find.text('أنا مصور'));
    await tester.tap(find.text('متابعة'));
    await tester.pumpAndSettle();

    expect(find.text('مريم'), findsOneWidget);
    expect(find.text('maryam@example.com'), findsOneWidget);
    expect(find.text('مصور'), findsOneWidget);
    expect(find.text('لوحة المصور'), findsOneWidget);

    await tester.tap(find.text('تسجيل الخروج'));
    await tester.pumpAndSettle();
    expect(find.text('تسجيل الدخول أو إنشاء حساب'), findsOneWidget);
    expect(find.text('مريم'), findsNothing);
  });

  testWidgets('a client can delete their account after confirming',
      (tester) async {
    _useTallScreen(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await _signIn(
      tester,
      email: 'client@example.com',
      name: 'خالد',
      photographer: false,
    );

    expect(find.text('عميل'), findsOneWidget);
    expect(find.text('سجّل كمصور'), findsOneWidget);

    await tester.tap(find.text('حذف الحساب'));
    await tester.pumpAndSettle();
    expect(find.text('حذف الحساب نهائياً؟'), findsOneWidget);

    // Cancelling keeps the account.
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(find.text('خالد'), findsOneWidget);

    await tester.tap(find.text('حذف الحساب'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('حذف الحساب'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('خالد'), findsNothing);
    expect(find.text('تسجيل الدخول أو إنشاء حساب'), findsOneWidget);

    // Let the confirmation snackbar finish.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('a returning user skips onboarding', (tester) async {
    _useTallScreen(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await _signIn(
      tester,
      email: 'sara@example.com',
      name: 'سارة',
      photographer: false,
    );
    await tester.tap(find.text('تسجيل الخروج'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('تسجيل الدخول أو إنشاء حساب'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'sara@example.com');
    await tester.tap(find.text('أرسل الرمز'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '123456');
    await tester.tap(find.text('تأكيد'));
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingPage), findsNothing);
    expect(find.text('سارة'), findsOneWidget);
  });
}
