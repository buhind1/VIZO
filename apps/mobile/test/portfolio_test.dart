import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_mobile/app/app.dart';
import 'package:vizo_mobile/core/providers.dart';
import 'package:vizo_mobile/features/auth/data/demo_backend.dart';
import 'package:vizo_mobile/features/photographer_public/presentation/public_photographer_page.dart';
import 'package:vizo_mobile/features/portfolio/application/portfolio_providers.dart';
import 'package:vizo_mobile/features/portfolio/data/portfolio_repository.dart';
import 'package:vizo_mobile/features/portfolio/presentation/portfolio_manager_page.dart';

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

Widget _app(_FakePicker picker) => ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(
            environment: AppEnvironment.dev,
            supabaseUrl: '',
            supabasePublishableKey: '',
          ),
        ),
        settingsStorageProvider.overrideWithValue(InMemorySettingsStorage()),
        imagePickerProvider.overrideWithValue(picker),
      ],
      child: const VizoApp(),
    );

void main() {
  testWidgets(
      'a photographer uploads work and sees their public page like a client',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final picker = _FakePicker();

    await tester.pumpWidget(_app(picker));
    await tester.pumpAndSettle();

    // Sign up as a photographer.
    await tester.tap(find.text('حسابي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تسجيل الدخول أو إنشاء حساب'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'lens@example.com');
    await tester.tap(find.text('أرسل الرمز'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '123456');
    await tester.tap(find.text('تأكيد'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'عدسة نورة');
    await tester.tap(find.text('أنا مصور'));
    await tester.tap(find.text('متابعة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('لوحة المصور'));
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
    expect(find.text('ما أضفت صور بعد'), findsOneWidget);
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
    await tester.tap(find.text('عرض ملفي كما يراه العملاء'));
    await tester.pumpAndSettle();
    expect(find.byType(PublicPhotographerPage), findsOneWidget);
    expect(find.text('عدسة نورة'), findsWidgets);
    expect(find.text('جديد'), findsOneWidget);
    expect(find.text('جلسة عائلية'), findsOneWidget);
    expect(find.text('600 د.إ'), findsOneWidget);
    expect(find.text('الأعمال'), findsOneWidget);

    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    }
  });
}
