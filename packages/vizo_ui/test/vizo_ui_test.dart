import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_ui/vizo_ui.dart';

void main() {
  test('light and dark themes use the brand accent', () {
    expect(VizoTheme.light().colorScheme.secondary, VizoColors.gold);
    expect(VizoTheme.dark().colorScheme.brightness, Brightness.dark);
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
}
