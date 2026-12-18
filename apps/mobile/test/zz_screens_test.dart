import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_core/vizo_core.dart';
import 'package:vizo_mobile/features/auth/application/auth_providers.dart';
import 'package:vizo_mobile/features/auth/data/demo_backend.dart';
import 'package:vizo_mobile/features/portfolio/data/portfolio_repository.dart';
import 'package:vizo_mobile/features/portfolio/presentation/work_thumb.dart';

import 'helpers.dart';

Future<Uint8List> scene(int i) async {
  final r = ui.PictureRecorder();
  final c = Canvas(r);
  final p = [0xFFF0A35E, 0xFFE9DCCD, 0xFF6F8488, 0xFFD9C7B3, 0xFF3A3A40, 0xFFF6E3CF, 0xFFC9B6A2];
  c.drawRect(const Rect.fromLTWH(0, 0, 300, 400), Paint()..color = Color(p[i % 7]));
  c.drawCircle(Offset(90.0 + i * 20, 150), 60, Paint()..color = Color(p[(i + 3) % 7]));
  c.drawOval(const Rect.fromLTWH(-80, 270, 460, 260), Paint()..color = const Color(0xFF7A4A30));
  final img = await r.endRecording().toImage(300, 400);
  return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
}

void main() {
  testWidgets('screens', (tester) async {
    final manifest = json.decode(await rootBundle.loadString('FontManifest.json')) as List;
    await tester.runAsync(() async {
      for (final f in manifest) {
        final l = FontLoader(f['family'] as String);
        for (final a in f['fonts'] as List) {
          l.addFont(rootBundle.load(a['asset'] as String));
        }
        await l.load();
      }
    });
    final demo = DemoBackend();
    await tester.runAsync(() async {
      await demo.signUp(email: 'a@b.co', password: 'secret123');
      await demo.confirmSignUp(email: 'a@b.co', code: DemoBackend.demoCode);
      await demo.becomePhotographer('استوديو لمسة');
      await demo.setMyCategories({1});
      await demo.setMyServiceAreas(const [ServiceArea(emirateCode: 'AUH'), ServiceArea(emirateCode: 'DXB')]);
      for (final (t, p, d, n) in [('باقة الزفاف الذهبية', 350000, 600, 400), ('باقة الخطوبة', 180000, 240, 150), ('جلسة أزياء', 90000, 120, 40)]) {
        await demo.savePackage(PhotoPackage(title: t, priceFils: p, durationMinutes: d, photosCount: n));
      }
      for (var i = 0; i < 9; i++) {
        if (i == 4 || i == 6) {
          await demo.addVideoToMyPortfolio(PickedVideo(bytes: kTransparentPixel, contentType: 'video/mp4', durationSeconds: 24));
        }
        await demo.addToMyPortfolio(PickedImage(bytes: await scene(i), contentType: 'image/png'));
      }
      final m = (await demo.fetchMine())!;
      await demo.updateMine(m.copyWith(isPublished: true, teamSize: 8, yearsExperience: 8, specialtyCategoryId: 1, bio: 'نوثّق أجمل لحظات يومكم بأسلوب طبيعي ودافئ.'));
    });
    final key = GlobalKey();
    var h = 844.0;
    void size(double height) {
      h = height;
      tester.view.physicalSize = Size(390, h);
      tester.view.devicePixelRatio = 1;
    }
    Future<void> shot(String name) async {
      for (var k = 0; k < 4; k++) {
        await tester.runAsync(() async {
          for (final e in find.byType(Image).evaluate()) {
            await precacheImage((e.widget as Image).image, e);
          }
        });
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.runAsync(() async {
        final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final img = await b.toImage();
        final s = base64Encode((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
        for (var i = 0, n = 0; i < s.length; i += 3000, n++) {
          // ignore: avoid_print
          print('SHOT|$name|$n|${s.substring(i, i + 3000 > s.length ? s.length : i + 3000)}');
        }
      });
    }
    addTearDown(tester.view.reset);
    size(1600);
    await tester.pumpWidget(RepaintBoundary(key: key, child: demoApp(overrides: [demoBackendProvider.overrideWithValue(demo)])));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حسابي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('معاينة'));
    await tester.pumpAndSettle();
    await shot('page');
    size(844);
    await tester.pumpAndSettle();
    await shot('top');
    await tester.tap(find.text('الكل'));
    await tester.pumpAndSettle();
    await shot('work');
    await tester.tap(find.byType(WorkThumb).first);
    await tester.pumpAndSettle();
    await shot('viewer');
    await drainSnackBars(tester);
  });
}
