// نظام تصميم حَبّة — ألوان الهوية فقط، خط Cairo Bold، بطاقات زجاجية فاخرة.
// كريمي #F7F3E8 — أخضر داكن #2F4A1E — ذهبي #D9A441. لا كحلي، لا أزرق.
import 'package:flutter/material.dart';
import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hugeicons/hugeicons.dart';

import 'models.dart';
import 'product_images.dart';

abstract class HabbaColors {
  static const cream = Color(0xFFF7F3E8);
  static const creamCard = Color(0xFFFFFDF6);
  static const green = Color(0xFF2F4A1E);
  static const greenDark = Color(0xFF1A300E);
  static const greenSoft = Color(0xFF3C5C28);
  static const gold = Color(0xFFD9A441);
  static const goldLight = Color(0xFFE8C85A);
  static const ink = Color(0xFF2F4A1E);
  static const muted = Color(0xFF6B7A5A);
  static const border = Color(0xFFE8DFC8);
}

/// توكنز ألوان الحالات الدلالية للطلبات:
/// جديد = ذهبي، جاهز = أخضر، تم التوصيل = باهت، متأخر = أحمر.
abstract class HabbaStatusTokens {
  static const newOrder = HabbaColors.gold;
  static const ready = HabbaColors.green;
  static const delivered = HabbaColors.muted; // باهت
  static const late = Color(0xFFB3261E); // أحمر

  /// لون الحالة لعرضه — المتأخر يسبق كل شيء (لم يوصل + مرّ وقتها).
  static Color statusColor(OrderStatus status, {bool isLate = false}) {
    if (isLate) return late;
    switch (status) {
      case OrderStatus.newOrder:
        return newOrder;
      case OrderStatus.ready:
        return ready;
      case OrderStatus.delivered:
        return delivered;
    }
  }
}

/// خط Cairo Bold مضمّن كأصل في التطبيق (assets/fonts/Cairo-Bold.ttf)،
/// و google_fonts مضبوط على عدم التحميل من الإنترنت، فيرجع لنفس عائلة
/// Cairo المضمّنة — فلا يعتمد العرض على جوال المستخدم ولا على الشبكة.
/// سلّم الطباعي الموحّد — مقاسات وارتفاعات أسطر ثابتة لكل النصوص.
/// تعديل حمزة 2026-12-28: ضبط النصوص حتى لا تكون محشورة — كل نص له مقاس
/// وارتفاع سطر واضح بدل الأنماط المتفرقة داخل الشاشات.
abstract class HabbaTextStyles {
  static const String _font = 'Cairo';

  /// رقم/قيمة مالية بارزة (نتيجة الحاسبة، إجمالي الطلب).
  static const TextStyle money = TextStyle(
    fontFamily: _font,
    fontSize: 18,
    fontWeight: FontWeight.w800,
    height: 1.3,
  );

  /// عنوان كبير (اسم التطبيق، رقم رئيسي في لوحة التحكم).
  static const TextStyle display = TextStyle(
    fontFamily: _font,
    fontSize: 26,
    fontWeight: FontWeight.w800,
    height: 1.35,
  );

  /// عنوان شاشة.
  static const TextStyle title = TextStyle(
    fontFamily: _font,
    fontSize: 20,
    fontWeight: FontWeight.w800,
    height: 1.4,
  );

  /// عنوان بطاقة أو قسم.
  static const TextStyle heading = TextStyle(
    fontFamily: _font,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.5,
  );

  /// نص أساسي (أسماء، صفوف معلومات).
  static const TextStyle body = TextStyle(
    fontFamily: _font,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.6,
  );

  /// نص ثانوي / وصف / ملاحظة.
  static const TextStyle caption = TextStyle(
    fontFamily: _font,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.6,
    color: HabbaColors.muted,
  );
}

ThemeData habbaTheme() {
  final base = FlexColorScheme.light(
    colors: const FlexSchemeColor(
      primary: HabbaColors.green,
      primaryContainer: HabbaColors.greenSoft,
      secondary: HabbaColors.gold,
      secondaryContainer: HabbaColors.goldLight,
      tertiary: HabbaColors.cream,
      appBarColor: HabbaColors.green,
    ),
    fontFamily: 'Cairo',
    surfaceMode: FlexSurfaceMode.highScaffoldLowSurface,
    blendLevel: 4,
    appBarStyle: FlexAppBarStyle.primary,
    useMaterial3: true,
  ).toTheme;
  final cairo = GoogleFonts.cairoTextTheme(base.textTheme).apply(
    fontFamily: 'Cairo',
    bodyColor: HabbaColors.ink,
    displayColor: HabbaColors.ink,
  );
  return base.copyWith(
    scaffoldBackgroundColor: HabbaColors.cream,
    textTheme: cairo.copyWith(
      displayLarge: cairo.displayLarge?.copyWith(
        fontWeight: FontWeight.w900,
        fontSize: 32,
      ),
      displayMedium: cairo.displayMedium?.copyWith(
        fontWeight: FontWeight.w900,
        fontSize: 26,
      ),
      titleLarge: cairo.titleLarge?.copyWith(
        fontWeight: FontWeight.w900,
        fontSize: 20,
      ),
      titleMedium: cairo.titleMedium?.copyWith(
        fontWeight: FontWeight.w900,
        fontSize: 17,
      ),
      bodyLarge: cairo.bodyLarge?.copyWith(
        // تسلسل طباعي (موكأب f0): نص الجسم w600–700، العناوين w800–900.
        fontWeight: FontWeight.w700,
        fontSize: 16,
      ),
      bodyMedium: cairo.bodyMedium?.copyWith(
        fontWeight: FontWeight.w600,
        fontSize: 15,
      ),
      labelLarge: cairo.labelLarge?.copyWith(
        fontWeight: FontWeight.w800,
        fontSize: 15,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: HabbaColors.green,
      foregroundColor: HabbaColors.cream,
      centerTitle: true,
      elevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: 'Cairo',
        fontWeight: FontWeight.w900,
        fontSize: 20,
        color: HabbaColors.cream,
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: HabbaColors.greenDark,
      selectedItemColor: HabbaColors.gold,
      unselectedItemColor: Color(0xFFB9C4A8),
      selectedLabelStyle: TextStyle(
        fontFamily: 'Cairo',
        fontWeight: FontWeight.w900,
        fontSize: 11,
      ),
      unselectedLabelStyle: TextStyle(
        fontFamily: 'Cairo',
        fontWeight: FontWeight.w800,
        fontSize: 11,
      ),
      type: BottomNavigationBarType.fixed,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: HabbaColors.gold,
        foregroundColor: HabbaColors.green,
        textStyle: const TextStyle(
          fontFamily: 'Cairo',
          fontWeight: FontWeight.w900,
          fontSize: 16,
        ),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 4,
        shadowColor: HabbaColors.gold.withValues(alpha: 0.4),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: HabbaColors.creamCard,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: HabbaColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: HabbaColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: HabbaColors.gold, width: 2),
      ),
      labelStyle: const TextStyle(
        fontFamily: 'Cairo',
        fontWeight: FontWeight.w800,
      ),
    ),
    cardTheme: CardThemeData(
      color: HabbaColors.creamCard,
      elevation: 3,
      shadowColor: HabbaColors.green.withValues(alpha: 0.15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: HabbaColors.border),
      ),
    ),
    dividerColor: HabbaColors.border,
  );
}

/// ValueNotifier لعرض الوضع — يقرؤه main.dart ويبدّله الإعدادات.
/// يُحفظ في Hive box ‏'habba_prefs' (مفتاح 'themeMode').
final ValueNotifier<ThemeMode> habbaThemeMode =
    ValueNotifier(ThemeMode.light);

/// الوضع الليلي — نفس الهوية (ذهبي/أخضر) على أسطح داكنة.
ThemeData habbaDarkTheme() {
  const darkScaffold = Color(0xFF141A10);
  const darkCard = Color(0xFF1E2618);
  const darkBorder = Color(0xFF2F3A28);
  const darkInk = Color(0xFFF0EDE4);

  final base = FlexColorScheme.dark(
    colors: const FlexSchemeColor(
      primary: HabbaColors.gold,
      primaryContainer: HabbaColors.greenSoft,
      secondary: HabbaColors.goldLight,
      secondaryContainer: HabbaColors.gold,
      tertiary: HabbaColors.green,
      appBarColor: HabbaColors.greenDark,
    ),
    fontFamily: 'Cairo',
    surfaceMode: FlexSurfaceMode.highScaffoldLowSurface,
    blendLevel: 4,
    appBarStyle: FlexAppBarStyle.primary,
    useMaterial3: true,
  ).toTheme;
  final cairo = GoogleFonts.cairoTextTheme(base.textTheme).apply(
    fontFamily: 'Cairo',
    bodyColor: darkInk,
    displayColor: darkInk,
  );
  return base.copyWith(
    scaffoldBackgroundColor: darkScaffold,
    textTheme: cairo.copyWith(
      displayLarge: cairo.displayLarge?.copyWith(fontWeight: FontWeight.w900, fontSize: 32),
      displayMedium: cairo.displayMedium?.copyWith(fontWeight: FontWeight.w900, fontSize: 26),
      titleLarge: cairo.titleLarge?.copyWith(fontWeight: FontWeight.w900, fontSize: 20),
      titleMedium: cairo.titleMedium?.copyWith(fontWeight: FontWeight.w900, fontSize: 17),
      bodyLarge: cairo.bodyLarge?.copyWith(fontWeight: FontWeight.w700, fontSize: 16),
      bodyMedium: cairo.bodyMedium?.copyWith(fontWeight: FontWeight.w600, fontSize: 15),
      labelLarge: cairo.labelLarge?.copyWith(fontWeight: FontWeight.w800, fontSize: 15),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: HabbaColors.greenDark,
      foregroundColor: HabbaColors.cream,
      centerTitle: true,
      elevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: 'Cairo',
        fontWeight: FontWeight.w900,
        fontSize: 20,
        color: HabbaColors.cream,
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: Color(0xFF0E1408),
      selectedItemColor: HabbaColors.gold,
      unselectedItemColor: Color(0xFF8A9478),
      selectedLabelStyle: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w900, fontSize: 11),
      unselectedLabelStyle: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w800, fontSize: 11),
      type: BottomNavigationBarType.fixed,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: HabbaColors.gold,
        foregroundColor: HabbaColors.greenDark,
        textStyle: const TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w900, fontSize: 16),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 4,
        shadowColor: HabbaColors.gold.withValues(alpha: 0.4),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: darkCard,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: darkBorder)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: darkBorder)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: HabbaColors.gold, width: 2)),
      labelStyle: const TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w800),
    ),
    cardTheme: CardThemeData(
      color: darkCard,
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: darkBorder),
      ),
    ),
    dividerColor: darkBorder,
  );
}

/// بطاقة فاخرة: كانت زجاج سائل (GlassContainer) — أُزيل الزجاج لإصلاح
/// بطء التمرير (شيدر لكل بطاقة + طبقة بملء الشاشة). الآن بطاقة كريمي
/// عادية بحدّ ذهبي وظل ناعم — نفس الشكل، بلا تكلفة الشيدر.
class HabbaCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const HabbaCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: HabbaColors.creamCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HabbaColors.border),
        boxShadow: [
          BoxShadow(
            color: HabbaColors.green.withValues(alpha: 0.10),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// بطاقة بيضاء كلاسيكية بحدّ ذهبي — تُستخدم حيث لا يناسب الزجاج.
class HabbaWhiteCard extends StatelessWidget {
  final Widget child;
  const HabbaWhiteCard({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HabbaColors.creamCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HabbaColors.border),
        boxShadow: [
          BoxShadow(
            color: HabbaColors.green.withValues(alpha: 0.10),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// صورة البطل: صورة منتجات حَبّة الحقيقية، بإطار ذهبي مستدير.
class HabbaHeroImage extends StatelessWidget {
  final double height;
  const HabbaHeroImage({super.key, this.height = 170});
  @override
  Widget build(BuildContext context) {
    // Blank in the golden test was an asset-load timing issue in the
    // test harness (real web/APK loads it fine); explicit width + a
    // logo fallback guarantee the frame is never empty.
    // The small camera button lets Hamza change the hero image from
    // the phone gallery; the choice is saved locally by ProductImageStore.
    final store = ProductImageStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) => Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Container(
              height: height,
              width: double.infinity,
              decoration: BoxDecoration(
                color: HabbaColors.creamCard,
                border: Border.all(color: HabbaColors.gold, width: 3),
                borderRadius: BorderRadius.circular(22),
              ),
              child: store.imageFor(
                ProductImageStore.heroKey,
                Image.asset(
                  'assets/hero-packs.jpg',
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: height,
                  cacheWidth: 1200, // فك ترميز بحد أقصى معقول لعرض الشاشة.
                  gaplessPlayback: true,
                  errorBuilder: (c, e, s) => Image.asset(
                    'assets/logo-habba-only.png',
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: height,
                  ),
                ),
                width: double.infinity,
                height: height,
              ),
            ),
          ),
          Positioned(
            left: 10,
            bottom: 10,
            child: Material(
              color: HabbaColors.gold,
              shape: const CircleBorder(),
              elevation: 3,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () async {
                  final ok = await store.pickAndSave(ProductImageStore.heroKey);
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'لم يتم تغيير الصورة',
                          style: TextStyle(fontFamily: 'Cairo'),
                        ),
                      ),
                    );
                  }
                },
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedCamera01,
                    color: HabbaColors.green,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.15, end: 0);
  }
}

/// حركة موشن موحّدة لقوائم البطاقات: كانت ظهوراً تدريجياً متدرّجاً
/// (fade + slide لكل بطاقة) — أُزيلت لإصلاح بطء التمرير؛ البطاقات
/// تظهر فوراً بلا حركة متكررة. تُبقى الدالة للتوافق مع الاستدعاءات.
extension HabbaStagger on Widget {
  Widget stagger(int index) => this;
}

/// زر ذهبي نابض (CTA): كان نبضاً متكرراً إلى الأبد (يعيد رسم الواجهة
/// كل 900ms حتى بدون تمرير) — أُزيل؛ الزر ثابت الآن.
extension HabbaPulse on Widget {
  Widget pulseCta() => this;
}
