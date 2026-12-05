import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_mobile/features/photographer/presentation/dashboard_page.dart';
import 'package:vizo_mobile/features/photographer/presentation/packages_pages.dart';

import 'helpers.dart';

Future<void> _signUpAsPhotographer(WidgetTester tester) => signUp(
      tester,
      email: 'studio@example.com',
      name: 'استوديو لمعة',
      photographer: true,
    );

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

    await tester.pumpWidget(demoApp());
    await tester.pumpAndSettle();
    await _signUpAsPhotographer(tester);

    await tester.tap(find.text('لوحتي'));
    await tester.pumpAndSettle();
    expect(find.byType(PhotographerDashboardPage), findsOneWidget);
    expect(find.text('ملفك مخفي عن العملاء'), findsOneWidget);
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
    expect(find.text('أكمل ملفك · 1 من 5'), findsOneWidget);

    // Service areas, with a travel fee for Sharjah
    await tester.tap(find.text('الإمارات التي أغطيها'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile, 'دبي'));
    await tester.tap(find.widgetWithText(CheckboxListTile, 'الشارقة'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).last, '100');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(find.text('أكمل ملفك · 2 من 5'), findsOneWidget);

    // Booking settings (in the "My profile" tab): switch to instant booking
    await tester.tap(find.text('ملفي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إعدادات الحجز'));
    await tester.pumpAndSettle();
    expect(find.text('تخصصك الرئيسي'), findsOneWidget);
    await tester.tap(find.text('إعدادات متقدمة'));
    await tester.pumpAndSettle();
    expect(find.text('مهلة الرد على الطلبات'), findsOneWidget,
        reason: 'request mode is the default');
    GoRouter.of(tester.element(find.text('مهلة الرد على الطلبات'))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch)); // instant confirmation on
    await tester.pump();
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(find.text('حجز فوري'), findsOneWidget);

    await tester.tap(find.text('إعدادات الحجز'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إعدادات متقدمة'));
    await tester.pumpAndSettle();
    expect(find.text('مهلة الرد على الطلبات'), findsNothing,
        reason: 'only request-mode photographers have a response window');
    GoRouter.of(tester.element(find.text('أقل مدة قبل موعد الجلسة'))).pop();
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.text('تخصصك الرئيسي'))).pop();
    await tester.pumpAndSettle();

    // Packages: a bad price is refused, then a package is added
    await tester.tap(find.text('الباقات والأسعار'));
    await tester.pumpAndSettle();
    expect(find.text('لا توجد لديك باقات بعد'), findsOneWidget);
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
    await tester.tap(find.text('نظرة عامة'));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNotNull);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text('ملفك ظاهر للعملاء'), findsOneWidget);

    await _drainSnackBars(tester);
  });

  testWidgets('a package can be edited and deleted', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(demoApp());
    await tester.pumpAndSettle();
    await _signUpAsPhotographer(tester);
    await tester.tap(find.text('لوحتي'));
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
    expect(find.text('لا توجد لديك باقات بعد'), findsOneWidget);

    await _drainSnackBars(tester);
  });
}
