import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_mobile/features/auth/application/auth_providers.dart';
import 'package:vizo_mobile/features/auth/data/demo_backend.dart';
import 'package:vizo_mobile/features/discovery/presentation/search_page.dart';
import 'package:vizo_mobile/features/discovery/presentation/search_results_page.dart';
import 'package:vizo_mobile/features/explore/presentation/explore_page.dart';
import 'package:vizo_mobile/features/portfolio/data/portfolio_repository.dart';

import 'helpers.dart';

/// A demo backend with one published wedding photographer in Dubai, and a
/// signed-in client.
Future<DemoBackend> _seeded() async {
  final demo = DemoBackend();
  await demo.signUp(email: 'luma@example.com', password: 'secret123');
  await demo.confirmSignUp(email: 'luma@example.com', code: DemoBackend.demoCode);
  await demo.becomePhotographer('استوديو لمسة');
  await demo.setMyCategories({1});
  await demo.setMyServiceAreas(const [ServiceArea(emirateCode: 'DXB')]);
  await demo.savePackage(
    const PhotoPackage(title: 'باقة الزفاف', priceFils: 90000, durationMinutes: 480),
  );
  await demo.addToMyPortfolio(
    PickedImage(bytes: kTransparentPixel, contentType: 'image/png'),
  );
  await demo.addToMyPortfolio(
    PickedImage(bytes: kTransparentPixel, contentType: 'image/png'),
  );
  // Clips stay out of the feed and the search covers.
  await demo.addVideoToMyPortfolio(
    PickedVideo(
      bytes: kTransparentPixel,
      contentType: 'video/mp4',
      durationSeconds: 24,
    ),
  );
  final mine = await demo.fetchMine();
  await demo.updateMine(mine!.copyWith(isPublished: true, teamSize: 3));
  await demo.signOut();

  await demo.signUp(email: 'client@example.com', password: 'secret123');
  await demo.confirmSignUp(
    email: 'client@example.com',
    code: DemoBackend.demoCode,
  );
  return demo;
}

void main() {
  test('feed and search find published photographers only', () async {
    final demo = await _seeded();

    final feed = await demo.fetchFeed(seed: 's');
    expect(feed, hasLength(2));
    expect(feed.first.displayName, 'استوديو لمسة');
    expect(feed.first.minPriceFils, 90000);
    expect(await demo.fetchFeed(seed: 's', categoryId: 3), isEmpty);

    expect(await demo.search(const SearchFilters(query: 'لمسة')), hasLength(1));
    expect(await demo.search(const SearchFilters(query: 'أعراس')), hasLength(1));
    expect(await demo.search(const SearchFilters(query: 'دبي')), hasLength(1));
    expect(
      await demo.search(const SearchFilters(emirates: {'AUH'})),
      isEmpty,
    );
    expect(
      await demo.search(const SearchFilters(maxPriceFils: 50000)),
      isEmpty,
    );
    // The demo's sample bookings fill some weekdays, so look for a free one.
    final freeDay = [
      for (var i = 1; i <= 7; i++) DateTime.now().add(Duration(days: i)),
    ].firstWhere((d) => DemoBackend.sampleBooked(d, 3) < 3);
    final dated = await demo.search(SearchFilters(date: freeDay));
    expect(dated.single.available, isNotNull);

    final id = feed.first.photographerId;
    await demo.setFavorite(id, saved: true);
    expect(await demo.fetchFavoriteIds(), {id});
    expect((await demo.fetchFavorites()).single.id, id);
    await demo.setFavorite(id, saved: false);
    expect(await demo.fetchFavorites(), isEmpty);
  });

  testWidgets('explore shows work full screen and saves the photographer',
      (tester) async {
    useTallScreen(tester);
    final demo = await _seeded();
    await tester.pumpWidget(
      demoApp(overrides: [demoBackendProvider.overrideWithValue(demo)]),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('استكشف'));
    await tester.pumpAndSettle();
    expect(find.byType(ExplorePage), findsOneWidget);
    expect(find.text('استوديو لمسة'), findsOneWidget);
    expect(find.text('احجز · من 900 د.إ'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('حفظ'));
    await tester.pumpAndSettle();
    expect(find.text('أُضيف إلى المفضلة'), findsOneWidget);
    await drainSnackBars(tester);
  });

  testWidgets('search suggests, then lists photographers with filters',
      (tester) async {
    useTallScreen(tester);
    final demo = await _seeded();
    await tester.pumpWidget(
      demoApp(overrides: [demoBackendProvider.overrideWithValue(demo)]),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('بحث'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchPage), findsOneWidget);
    expect(find.text('تصفّح حسب النوع'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'أعر');
    await tester.pumpAndSettle();
    expect(find.text('نوع تصوير'), findsOneWidget);
    await tester.tap(find.text('ابحث عن «أعر»'));
    await tester.pumpAndSettle();

    expect(find.byType(SearchResultsPage), findsOneWidget);
    expect(find.text('مصوّر واحد'), findsOneWidget);
    expect(find.text('استوديو لمسة'), findsOneWidget);

    // Filtering to another emirate leaves nobody.
    await tester.tap(find.byTooltip('الفلاتر'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'أبوظبي'));
    await tester.pump();
    await tester.tap(find.text('عرض النتائج'));
    await tester.pumpAndSettle();
    expect(find.text('لا توجد نتائج مطابقة'), findsOneWidget);
  });

  testWidgets('home lists real photographers', (tester) async {
    useTallScreen(tester);
    final demo = await _seeded();
    await tester.pumpWidget(
      demoApp(overrides: [demoBackendProvider.overrideWithValue(demo)]),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('استوديو لمسة'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('استوديو لمسة'), findsOneWidget);
    await tester.tap(find.text('استوديو لمسة'));
    await tester.pumpAndSettle();
    expect(find.text('باقة الزفاف'), findsOneWidget,
        reason: 'packages show on the profile without a tab');
    expect(find.text('الأعمال'), findsOneWidget);

    await tester.tap(find.text('الكل'));
    await tester.pumpAndSettle();
    expect(find.text('الكل 3'), findsOneWidget);
  });
}
