import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_ui/vizo_ui.dart';

void main() {
  test('light theme uses the C9 brand colours and font', () {
    final theme = VizoTheme.light();
    expect(theme.colorScheme.primary, VizoColors.charcoal);
    expect(theme.colorScheme.secondary, VizoColors.orange);
    expect(theme.scaffoldBackgroundColor, VizoColors.cream);
    expect(theme.textTheme.bodyMedium?.fontFamily,
        contains(VizoTypography.fontFamily));
  });

  test('dark theme keeps the orange accent', () {
    final theme = VizoTheme.dark();
    expect(theme.colorScheme.brightness, Brightness.dark);
    expect(theme.colorScheme.primary, VizoColors.orange);
  });

  testWidgets('VizoEmptyState renders in RTL', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: VizoTheme.light(),
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: VizoEmptyState(
              icon: Icons.photo_camera_outlined,
              title: 'لا توجد حجوزات بعد',
              message: 'ستظهر حجوزاتك هنا',
            ),
          ),
        ),
      ),
    );

    expect(find.text('لا توجد حجوزات بعد'), findsOneWidget);
    expect(find.text('ستظهر حجوزاتك هنا'), findsOneWidget);
    expect(find.byIcon(Icons.photo_camera_outlined), findsOneWidget);
  });

  testWidgets('VizoLogo stays left-to-right inside an RTL screen',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: VizoTheme.light(),
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: Center(child: VizoLogo(size: 40))),
        ),
      ),
    );

    expect(find.text('viz'), findsOneWidget);
    expect(find.byType(VizoSunLens), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('viz'))),
      TextDirection.ltr,
    );
  });
}
