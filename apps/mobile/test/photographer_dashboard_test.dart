import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_mobile/app/app.dart';
import 'package:vizo_mobile/core/providers.dart';
import 'package:vizo_mobile/features/photographer/presentation/dashboard_page.dart';
import 'package:vizo_mobile/features/photographer/presentation/packages_pages.dart';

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

Future<void> _signUpAsPhotographer(WidgetTester tester) async {
  await tester.tap(find.text('حسابي'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('تسجيل الدخول أو إنشاء حساب'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), 'studio@example.com');
  await tester.tap(find.text('أرسل الرمز'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), '123456');
  await tester.tap(find.text('تأكيد'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), 'استوديو لمعة');
  await tester.tap(find.text('أنا مصور'));
  await tester.tap(find.text('متابعة'));
  await tester.pumpAndSettle();
}

Future<void> _tapField(WidgetTester tester, String label, String text) =>
    tester.enterText(find.widgetWithText(TextField, label), text);

/// Lets queued "Saved" messages finish.
Future<void> _drainSnackBars(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('a photographer completes their profile and goes live',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await _signUpAsPhotographer(tester);

    await tester.tap(find.text('لوحة المصور'));
    await tester.pumpAndSettle();
    expect(find.byType(PhotographerDashboardPage), findsOneWidget);
    expect(find.text('ملفك مخفي عن العملاء'), findsOneWidget);
    expect(find.text('فئة تصوير واحدة على الأقل'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull,
        reason: 'cannot go live with missing information');

    // Categories
    await tester.tap(find.text('فئات التصوير'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'أعراس'));
    await tester.tap(find.widgetWithText(FilterChip, 'مناسبات'));
    await tester.pump();
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(find.text('المحدد: 2'), findsOneWidget);

    // Service areas, with a travel fee for Sharjah
    await tester.tap(find.text('الإمارات التي أغطيها'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile, 'دبي'));
    await tester.tap(find.widgetWithText(CheckboxListTile, 'الشارقة'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).last, '100');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(find.text('فئة تصوير واحدة على الأقل'), findsNothing);
    expect(find.text('إمارة واحدة على الأقل تغطيها'), findsNothing);

    // Booking settings: switch to instant booking
    await tester.tap(find.text('إعدادات الحجز'));
    await tester.pumpAndSettle();
    expect(find.text('مهلة الرد على الطلبات'), findsOneWidget);
    await tester.tap(find.text('حجز فوري'));
    await tester.pump();
    expect(find.text('مهلة الرد على الطلبات'), findsNothing,
        reason: 'only request-mode photographers have a response window');
    await tester.tap(find.text('ساعتان'));
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    // Packages: a bad price is refused, then a package is added
    await tester.tap(find.text('الباقات والأسعار'));
    await tester.pumpAndSettle();
    expect(find.text('ما عندك باقات بعد'), findsOneWidget);
    await _drainSnackBars(tester); // the "Saved" message would cover the button
    await tester.tap(find.text('إضافة باقة'));
    await tester.pumpAndSettle();
    await _tapField(tester, 'اسم الباقة', 'باقة العرس الذهبية');
    await _tapField(tester, 'السعر (د.إ)', 'abc');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(find.text('اكتب سعراً لا يقل عن درهم واحد'), findsOneWidget);

    await _tapField(tester, 'السعر (د.إ)', '٤٥٠٠');
    await _tapField(tester, 'عدد الصور المعدّلة', '150');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(find.text('باقة العرس الذهبية'), findsOneWidget);
    expect(find.text('4500 د.إ'), findsOneWidget);

    // Back on the dashboard: everything is complete, so it can go live
    GoRouter.of(tester.element(find.byType(PackagesPage))).pop();
    await tester.pumpAndSettle();
    expect(find.text('حجز فوري'), findsOneWidget);
    expect(find.text('باقة واحدة متاحة على الأقل'), findsNothing);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text('ملفك ظاهر للعملاء'), findsOneWidget);

    await _drainSnackBars(tester);
  });

  testWidgets('a package can be edited and deleted', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await _signUpAsPhotographer(tester);
    await tester.tap(find.text('لوحة المصور'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الباقات والأسعار'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('إضافة باقة'));
    await tester.pumpAndSettle();
    await _tapField(tester, 'اسم الباقة', 'جلسة منتجات');
    await _tapField(tester, 'السعر (د.إ)', '800');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('جلسة منتجات'));
    await tester.pumpAndSettle();
    await _tapField(tester, 'السعر (د.إ)', '950');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(find.text('950 د.إ'), findsOneWidget);

    await tester.tap(find.text('جلسة منتجات'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('حذف الباقة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();
    expect(find.text('جلسة منتجات'), findsNothing);
    expect(find.text('ما عندك باقات بعد'), findsOneWidget);

    await _drainSnackBars(tester);
  });
}
