import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_mobile/features/auth/data/demo_backend.dart';
import 'package:vizo_mobile/features/photographer_public/presentation/public_photographer_page.dart';
import 'package:vizo_mobile/features/portfolio/application/portfolio_providers.dart';
import 'package:vizo_mobile/features/portfolio/data/portfolio_repository.dart';
import 'package:vizo_mobile/features/portfolio/presentation/portfolio_manager_page.dart';

import 'helpers.dart';

class _FakePicker implements ImagePickerService {
  int requestedLimit = 0;

  @override
  Future<List<PickedImage>> pickImages({required int limit}) async {
    requestedLimit = limit;
    return [
      for (var i = 0; i < 2; i++)
        PickedImage(bytes: kTransparentPixel, contentType: 'image/png'),
    ];
  }
}

void main() {
  testWidgets(
      'a photographer uploads work and sees their public page like a client',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final picker = _FakePicker();

    await tester.pumpWidget(
      demoApp(overrides: [imagePickerProvider.overrideWithValue(picker)]),
    );
    await tester.pumpAndSettle();

    await signUp(
      tester,
      email: 'lens@example.com',
      name: 'عدسة نورة',
      photographer: true,
    );
    await tester.tap(find.text('لوحتي'));
    await tester.pumpAndSettle();

    // Add a package so the public page has something to book.
    await tester.tap(find.text('الباقات والأسعار'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة باقة'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'اسم الباقة'), 'جلسة عائلية');
    await tester.enterText(find.widgetWithText(TextField, 'السعر (د.إ)'), '600');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.text('جلسة عائلية'))).pop();
    await tester.pumpAndSettle();

    // Portfolio: upload two photos, then delete one.
    await tester.tap(find.text('معرض الأعمال'));
    await tester.pumpAndSettle();
    expect(find.text('لم تُضف صوراً بعد'), findsOneWidget);
    // Let the "Saved" message clear so it doesn't cover the button.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة صور'));
    await tester.pumpAndSettle();
    expect(picker.requestedLimit, maxPortfolioItems);
    expect(find.text('2 من 30 صورة'), findsOneWidget);

    await tester.tap(find.byType(Ink).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();
    expect(find.text('1 من 30 صورة'), findsOneWidget);

    GoRouter.of(tester.element(find.byType(PortfolioManagerPage))).pop();
    await tester.pumpAndSettle();

    // The public page shows the profile, package and work.
    await tester.tap(find.text('ملفي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('عرض ملفي كما يراه العملاء'));
    await tester.pumpAndSettle();
    expect(find.byType(PublicPhotographerPage), findsOneWidget);
    expect(find.text('عدسة نورة'), findsWidgets);
    expect(find.text('جديد'), findsOneWidget);
    expect(find.text('الأعمال'), findsOneWidget);
    expect(find.text('لم يُضف المصوّر أعمالاً بعد'), findsNothing,
        reason: 'the work tab opens first and shows the photos');
    await tester.tap(find.byTooltip('الباقات'));
    await tester.pumpAndSettle();
    expect(find.text('جلسة عائلية'), findsOneWidget);
    expect(find.text('600 د.إ'), findsOneWidget);
    await tester.tap(find.byTooltip('التوفر'));
    await tester.pumpAndSettle();
    expect(find.text('الرقم تحت التاريخ = عدد المصورين المتاحين'), findsOneWidget);

    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    }
  });
}
