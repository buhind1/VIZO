import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_mobile/features/auth/presentation/forgot_password_page.dart';
import 'package:vizo_mobile/features/auth/presentation/onboarding_page.dart';
import 'package:vizo_mobile/features/auth/presentation/sign_in_page.dart';
import 'package:vizo_mobile/features/auth/presentation/sign_up_page.dart';
import 'package:vizo_mobile/features/auth/presentation/verify_code_page.dart';

import 'helpers.dart';

Future<void> _openSignIn(WidgetTester tester) async {
  await tester.tap(find.text('حسابي'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('تسجيل الدخول أو إنشاء حساب'));
  await tester.pumpAndSettle();
}

Future<void> _signIn(WidgetTester tester, String email, String password) async {
  await tester.enterText(field('البريد الإلكتروني'), email);
  await tester.enterText(field('كلمة المرور'), password);
  await tester.tap(find.widgetWithText(FilledButton, 'تسجيل الدخول'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sign-in screen offers email, Apple and Google',
      (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(demoApp());
    await tester.pumpAndSettle();
    await _openSignIn(tester);

    expect(find.byType(SignInPage), findsOneWidget);
    expect(field('البريد الإلكتروني'), findsOneWidget);
    expect(field('كلمة المرور'), findsOneWidget);
    expect(find.text('نسيت كلمة المرور؟'), findsOneWidget);
    expect(find.text('المتابعة باستخدام Apple'), findsOneWidget);
    expect(find.text('المتابعة باستخدام Google'), findsOneWidget);
  });

  testWidgets('create an account, confirm the email, then sign out and in',
      (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(demoApp());
    await tester.pumpAndSettle();
    await _openSignIn(tester);

    await tester.tap(find.widgetWithText(TextButton, 'إنشاء حساب'));
    await tester.pumpAndSettle();
    expect(find.byType(SignUpPage), findsOneWidget);

    // A short password is refused.
    await tester.enterText(field('البريد الإلكتروني'), 'Maryam@Example.com');
    await tester.enterText(field('كلمة المرور'), '123');
    await tester.tap(find.widgetWithText(FilledButton, 'إنشاء حساب'));
    await tester.pumpAndSettle();
    expect(find.text('يجب ألا تقل كلمة المرور عن 8 أحرف'), findsOneWidget);

    await tester.enterText(field('كلمة المرور'), 'vizo2026!');
    await tester.tap(find.widgetWithText(FilledButton, 'إنشاء حساب'));
    await tester.pumpAndSettle();
    expect(find.byType(VerifyCodePage), findsOneWidget);
    expect(find.text('الوضع التجريبي: استخدم الرمز 123456'), findsOneWidget);

    // Wrong code, then the right one.
    await tester.enterText(find.byType(TextField), '000000');
    await tester.tap(find.text('تأكيد'));
    await tester.pumpAndSettle();
    expect(find.text('الرمز غير صحيح أو انتهت صلاحيته'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '123456');
    await tester.tap(find.text('تأكيد'));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingPage), findsOneWidget);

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

    await tester.tap(find.text('تسجيل الخروج'));
    await tester.pumpAndSettle();
    expect(find.text('مريم'), findsNothing);

    // Wrong password, then the right one; no onboarding the second time.
    await tester.tap(find.text('تسجيل الدخول أو إنشاء حساب'));
    await tester.pumpAndSettle();
    await _signIn(tester, 'maryam@example.com', 'wrong-pass');
    expect(find.text('البريد الإلكتروني أو كلمة المرور غير صحيحة'), findsOneWidget);
    await _signIn(tester, 'maryam@example.com', 'vizo2026!');
    expect(find.byType(OnboardingPage), findsNothing);
    expect(find.text('مريم'), findsOneWidget);
  });

  testWidgets('a forgotten password is reset with an emailed code',
      (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(demoApp());
    await tester.pumpAndSettle();
    await signUp(tester, email: 'sara@example.com', name: 'سارة');
    await tester.tap(find.text('تسجيل الخروج'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('تسجيل الدخول أو إنشاء حساب'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('نسيت كلمة المرور؟'));
    await tester.pumpAndSettle();
    expect(find.byType(ForgotPasswordPage), findsOneWidget);

    await tester.enterText(field('البريد الإلكتروني'), 'sara@example.com');
    await tester.tap(find.text('أرسل الرمز'));
    await tester.pumpAndSettle();
    await tester.enterText(field('الرمز'), '123456');
    await tester.enterText(field('كلمة المرور الجديدة'), 'newpass99');
    await tester.tap(find.text('حفظ كلمة المرور وتسجيل الدخول'));
    await tester.pumpAndSettle();
    expect(find.text('سارة'), findsOneWidget);

    // The new password works.
    await tester.tap(find.text('تسجيل الخروج'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تسجيل الدخول أو إنشاء حساب'));
    await tester.pumpAndSettle();
    await _signIn(tester, 'sara@example.com', 'newpass99');
    expect(find.text('سارة'), findsOneWidget);
  });

  testWidgets('Google sign-in works in the demo and lands on the account',
      (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(demoApp());
    await tester.pumpAndSettle();
    await _openSignIn(tester);

    await tester.tap(find.text('المتابعة باستخدام Google'));
    await tester.pumpAndSettle();
    expect(find.text('Google User'), findsOneWidget);
    expect(find.text('google.user@demo.vizo'), findsOneWidget);
  });

  testWidgets('a client can delete their account after confirming',
      (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(demoApp());
    await tester.pumpAndSettle();
    await signUp(tester, email: 'client@example.com', name: 'خالد');

    expect(find.text('عميل'), findsOneWidget);
    // Deleting lives in Personal info.
    await tester.tap(find.text('البيانات الشخصية'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف الحساب'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);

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

    await drainSnackBars(tester);
  });
}
