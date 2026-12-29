// Temporary golden screenshots of the real Habba UI (not mockups).
// Renders the actual app with flutter_tester and captures goldens.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:granola_app/main.dart';
import 'package:granola_app/store.dart';

Future<void> _pumpHome(WidgetTester tester) async {
  // 1x DPR: 3x software rendering of the liquid-glass shaders took >10 min.
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  // مخزن مُبذّر جاهز متزامناً — بدون حقن، يُحمّل Hive عبر I/O حقيقي
  // فلا تكتمل القراءة داخل الاختبار وتبقى اللقطة spinner فقط.
  await tester.pumpWidget(HabbaApp(store: _seededStore(), syncOnOpen: false));
  await tester.pump(const Duration(milliseconds: 300));
  // Let staggered animations run; do NOT pumpAndSettle (pulse repeats forever).
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// عميلان + طلبان (أحدهما عبر واتساب) — محتوى حقيقياً في اللقطات الذهبية.
AppStore _seededStore() {
  final store = AppStore();
  final c1 = store.addCustomer('أم خالد', '771234567', 'صنعاء');
  store.addCustomer('أبو سام', '777654321', 'عدن');
  final r = store.recipes.first;
  final p = store.packages.first;
  store.addOrder(
    customerId: c1.id,
    recipeId: r.id,
    packageId: p.id,
    qty: 2,
    sellTotal: 12000,
    paid: 8000,
    source: 'whatsapp_forward',
  );
  store.addOrder(
    customerId: c1.id,
    recipeId: r.id,
    packageId: p.id,
    qty: 1,
    sellTotal: 6000,
    paid: 6000,
  );
  return store;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    // Hive needs a path before the app state opens its box; without it
    // Hive reports an uncaught zone error in tests. Empty temp dir =
    // first-run defaults, exactly like a fresh install.
    final dir = await Directory.systemTemp.createTemp('habba_golden');
    Hive.init(dir.path);
    final loader = FontLoader('Cairo');
    loader.addFont(rootBundle.load('assets/fonts/Cairo-Bold.ttf'));
    await loader.load();
    try {
      await LiquidGlassWidgets.initialize();
    } catch (_) {
      // Shader warmup needs platform channels; ignore in tests.
    }
  });

  testWidgets('Home screen — real render', (tester) async {
    await _pumpHome(tester);
    await expectLater(
      find.byType(HabbaApp),
      matchesGoldenFile('goldens/real-home.png'),
    );
  });

  testWidgets('Calculator screen — real render', (tester) async {
    await _pumpHome(tester);
    // حدّد تبويب شريط التنقل صراحةً: نص «الحاسبة» يطرأ أيضاً على بلاطة
    // الخدمة في الرئيسية — بلا this finder يصبح tap غامضاً.
    await tester.tap(
      find.descendant(
        of: find.byType(BottomNavigationBar),
        matching: find.text('الحاسبة'),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await expectLater(
      find.byType(HabbaApp),
      matchesGoldenFile('goldens/real-calculator.png'),
    );
  });

  testWidgets('Reports screen — real render (f8 mockup)', (tester) async {
    await _pumpHome(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(BottomNavigationBar),
        matching: find.text('التقارير'),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await expectLater(
      find.byType(HabbaApp),
      matchesGoldenFile('goldens/real-reports.png'),
    );
  });
}
