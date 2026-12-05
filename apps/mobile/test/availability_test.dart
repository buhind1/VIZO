import 'package:flutter_test/flutter_test.dart';
import 'package:vizo_mobile/features/auth/data/demo_backend.dart';

import 'helpers.dart';

void main() {
  testWidgets('a photographer sets up a team and closes a day',
      (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(demoApp());
    await tester.pumpAndSettle();
    await signUp(
      tester,
      email: 'team@example.com',
      name: 'استوديو الفريق',
      photographer: true,
    );

    await tester.tap(find.text('لوحتي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إدارة حجوزاتي'));
    await tester.pumpAndSettle();
    expect(find.text('مصوّر منفرد · حجز واحد في اليوم'), findsOneWidget);

    // Booking settings: work with a team of three.
    await tester.tap(find.byTooltip('إعدادات الحجز'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مع فريق'));
    await tester.pump();
    expect(find.text('تُحسب الحجوزات على عدد الفريق'), findsOneWidget);
    expect(find.text('= حجزان في اليوم'), findsOneWidget);
    await tester.tap(find.byTooltip('زيادة'));
    await tester.pump();
    expect(find.text('= 3 حجوزات في اليوم'), findsOneWidget);
    await tester.tap(find.text('أعراس'));
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    await drainSnackBars(tester);

    expect(find.text('فريق من 3 مصورين · 3 حجوزات في اليوم'), findsOneWidget);

    // The colour key opens from the small (!) button.
    await tester.tap(find.text('!'));
    await tester.pumpAndSettle();
    expect(find.text('الفريق بأكمله متاح'), findsOneWidget);
    expect(find.text('مغلق، أغلقته بنفسك'), findsOneWidget);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    // Today is selected: close it, then reopen it.
    await tester.tap(find.text('إغلاق اليوم'));
    await tester.pumpAndSettle();
    expect(find.text('هذا اليوم مغلق، ولا يمكن للعملاء حجزه.'), findsOneWidget);
    await tester.tap(find.text('فتح اليوم'));
    await tester.pumpAndSettle();
    expect(find.text('إغلاق اليوم'), findsOneWidget);
    await drainSnackBars(tester);

    // Advanced settings: choose from a sheet, then make today's weekday a
    // weekly holiday.
    await tester.tap(find.byTooltip('إعدادات الحجز'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إعدادات متقدمة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('أقل مدة قبل موعد الجلسة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('يومان').last);
    await tester.pumpAndSettle();
    expect(find.text('يومان'), findsOneWidget);

    await tester.tap(find.text('الإجازات الثابتة'));
    await tester.pumpAndSettle();
    const names = ['أحد', 'إثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت'];
    final todayName = names[DateTime.now().weekday % 7];
    await tester.tap(find.text(todayName).first);
    await tester.pump();
    expect(find.text('لن تستقبل حجوزات يوم $todayName من كل أسبوع.'),
        findsOneWidget);
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(find.text('كل $todayName'), findsOneWidget);

    await drainSnackBars(tester); // the "Saved" message covers the button
    await tester.tap(find.text('حفظ')); // advanced settings
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ')); // booking settings
    await tester.pumpAndSettle();
    expect(find.text('هذا اليوم من إجازاتك الثابتة.'), findsOneWidget);

    await drainSnackBars(tester);
  });

  test('sample bookings never exceed the team', () {
    for (var d = 1; d <= 31; d++) {
      for (final team in [1, 2, 3, 8]) {
        final booked = DemoBackend.sampleBooked(DateTime(2026, 12, d), team);
        expect(booked, inInclusiveRange(0, team));
      }
    }
  });
}
