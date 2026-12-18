import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_mobile/features/auth/data/demo_backend.dart';
import 'package:vizo_mobile/features/photographer_public/presentation/photographer_work_page.dart';
import 'package:vizo_mobile/features/photographer_public/presentation/public_photographer_page.dart';
import 'package:vizo_mobile/features/photographer_public/presentation/work_viewer_page.dart';
import 'package:vizo_mobile/features/portfolio/application/portfolio_providers.dart';
import 'package:vizo_mobile/features/portfolio/data/portfolio_repository.dart';
import 'package:vizo_mobile/features/portfolio/presentation/portfolio_manager_page.dart';
import 'package:vizo_mobile/features/portfolio/presentation/work_thumb.dart';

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

class _FakeVideoPicker implements VideoPickerService {
  VideoRejected? next;

  @override
  Future<PickedVideo?> pickVideo() async {
    if (next case final problem?) throw problem;
    return PickedVideo(
      bytes: kTransparentPixel,
      contentType: 'video/mp4',
      durationSeconds: 24,
    );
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
    final clips = _FakeVideoPicker();

    await tester.pumpWidget(
      demoApp(overrides: [
        imagePickerProvider.overrideWithValue(picker),
        videoPickerProvider.overrideWithValue(clips),
      ]),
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

    await tester.tap(find.byType(WorkThumb).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();
    expect(find.text('1 من 30 صورة'), findsOneWidget);

    // Clips: one that is too long is refused, a short one is added.
    clips.next = const VideoRejected(VideoProblem.tooLong);
    await tester.tap(find.text('إضافة مقطع'));
    await tester.pumpAndSettle();
    expect(find.text('مدة المقطع أطول من دقيقة واحدة'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    clips.next = null;
    await tester.tap(find.text('إضافة مقطع'));
    await tester.pumpAndSettle();
    expect(find.text('1 من 5 مقاطع'), findsOneWidget);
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
    expect(find.text('جلسة عائلية'), findsOneWidget);
    expect(find.text('600 د.إ'), findsOneWidget);
    expect(find.text('يبدأ من 600 د.إ'), findsOneWidget);
    await tester.ensureVisible(
      find.text('الرقم تحت التاريخ = عدد المصورين المتاحين'),
    );
    await tester.pumpAndSettle();

    // A package opens its details.
    await tester.ensureVisible(find.text('جلسة عائلية'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('جلسة عائلية'));
    await tester.pumpAndSettle();
    expect(find.text('جلسة عائلية'), findsNWidgets(2));
    Navigator.of(tester.element(find.text('جلسة عائلية').last)).pop();
    await tester.pumpAndSettle();

    // "All" opens every photo and clip; the filter narrows them.
    await tester.ensureVisible(find.text('الكل'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الكل'));
    await tester.pumpAndSettle();
    expect(find.byType(PhotographerWorkPage), findsOneWidget);
    expect(find.text('أعمال عدسة نورة'), findsOneWidget);
    expect(find.text('صورة واحدة · مقطع واحد'), findsOneWidget);
    expect(find.byType(WorkThumb), findsNWidgets(2));
    await tester.tap(find.text('فيديو 1'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkThumb), findsOneWidget);
    expect(find.text('0:24'), findsOneWidget);
    await tester.tap(find.text('صور 1'));
    await tester.pumpAndSettle();

    // A photo opens full screen, within the chosen filter.
    await tester.tap(find.byType(WorkThumb));
    await tester.pumpAndSettle();
    expect(find.byType(WorkViewerPage), findsOneWidget);
    expect(find.text('1 / 1'), findsOneWidget);
    expect(find.text('احجز جلسة مماثلة'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // A clip that can't play says so (tests have no video player).
    await tester.tap(find.text('فيديو 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(WorkThumb));
    await tester.pumpAndSettle();
    expect(find.text('تعذّر تشغيل المقطع'), findsOneWidget);

    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    }
  });
}
