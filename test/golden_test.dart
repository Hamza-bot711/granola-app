// Temporary golden screenshots of the real Habba UI (not mockups).
// Renders the actual app with flutter_tester and captures goldens.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:granola_app/main.dart';

Future<void> _pumpHome(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1170, 2532); // 390x844 @3x
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(const HabbaApp());
  // Let staggered animations run; do NOT pumpAndSettle (pulse repeats forever).
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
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
}
