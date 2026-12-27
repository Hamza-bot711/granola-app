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

Future<void> _pumpHome(WidgetTester tester) async {
  // 1x DPR: 3x software rendering of the liquid-glass shaders took >10 min.
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(const HabbaApp());
  await tester.pump(const Duration(milliseconds: 300));
  // Let staggered animations run; do NOT pumpAndSettle (pulse repeats forever).
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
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
    await tester.tap(find.text('الحاسبة'));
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
    // Bottom nav: التقارير (آخر تبويب) — بطاقة الخدمة قد تكون خارج الشاشة.
    await tester.tap(find.text('التقارير').last);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await expectLater(
      find.byType(HabbaApp),
      matchesGoldenFile('goldens/real-reports.png'),
    );
  });
}
