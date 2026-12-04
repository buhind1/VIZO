import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_admin/main.dart';

void main() {
  testWidgets('admin shell starts in Arabic RTL and switches sections',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const VizoAdminApp());
    await tester.pumpAndSettle();

    expect(
      Directionality.of(tester.element(find.byType(AdminHomePage))),
      TextDirection.rtl,
    );

    await tester.tap(find.text('الحجوزات'));
    await tester.pumpAndSettle();

    // Once in the rail and once in the page title.
    expect(find.text('الحجوزات'), findsNWidgets(2));
  });
}
