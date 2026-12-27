// تطبيق حَبّة — سناك صحي خالٍ من المضافات
// حاسبة، وصفات، عبوات، عملاء، طلبات، مخزون، تقارير، إشعارات
// عربي RTL بالكامل. الخطة الكاملة: ../granola-app-full-plan.md
// الأسعار: ../granola-pricing.md (فواتير 27 ديسمبر 2026)

import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:hugeicons/hugeicons.dart';
import 'screens.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // الخط مضمّن كأصل في التطبيق — لا تحميل من الإنترنت عند التشغيل.
  GoogleFonts.config.allowRuntimeFetching = false;
  await LiquidGlassWidgets.initialize();
  runApp(const HabbaApp());
}

class HabbaApp extends StatefulWidget {
  const HabbaApp({super.key});
  @override
  State<HabbaApp> createState() => _HabbaAppState();
}

class _HabbaAppState extends State<HabbaApp> {
  final AppStore store = AppStore();
  int _index = 0;

  static const _titles = [
    'الرئيسية',
    'الحاسبة',
    'الوصفات',
    'العبوات',
    'العملاء',
    'الطلبات',
    'المخزون والفواتير',
    'التقارير',
    'الإعدادات',
  ];

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(store: store, onNavigate: () {}),
      CalculatorScreen(store: store),
      RecipesScreen(store: store),
      PackagesScreen(store: store),
      CustomersScreen(store: store),
      OrdersScreen(store: store),
      InventoryScreen(store: store),
      ReportsScreen(store: store),
      SettingsScreen(store: store),
    ];
    return MaterialApp(
      title: 'حَبّة',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: habbaTheme(),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset('assets/logo-habba-icon.png',
                      width: 38, height: 38, fit: BoxFit.cover),
                ),
                const SizedBox(width: 10),
                Text(_titles[_index]),
              ],
            ),
          ),
          // طبقة زجاج سائل واحدة لكل الشاشات (أداء أفضل من طبقة لكل بطاقة).
          body: AdaptiveLiquidGlassLayer(
            child: PageTransitionSwitcher(
              duration: const Duration(milliseconds: 350),
              transitionBuilder: (child, animation, secondaryAnimation) =>
                  FadeThroughTransition(
                animation: animation,
                secondaryAnimation: secondaryAnimation,
                child: child,
              ),
              child: KeyedSubtree(
                key: ValueKey<int>(_index),
                child: pages[_index],
              ),
            ),
          ),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _index,
            onTap: (i) => setState(() => _index = i),
            // في RTL يظهر أول عنصر على اليمين تلقائياً:
            // الرئيسية يميناً، ثم الحاسبة، الوصفات، العبوات، العملاء،
            // الطلبات، المخزون، التقارير، الإعدادات يساراً.
            items: const [
              BottomNavigationBarItem(
                  icon: HugeIcon(icon: HugeIcons.strokeRoundedHome01), label: 'الرئيسية'),
              BottomNavigationBarItem(
                  icon: HugeIcon(icon: HugeIcons.strokeRoundedCalculator01),
                  label: 'الحاسبة'),
              BottomNavigationBarItem(
                  icon: HugeIcon(icon: HugeIcons.strokeRoundedCookingPot),
                  label: 'الوصفات'),
              BottomNavigationBarItem(
                  icon: HugeIcon(icon: HugeIcons.strokeRoundedPackage01), label: 'العبوات'),
              BottomNavigationBarItem(
                  icon: HugeIcon(icon: HugeIcons.strokeRoundedUserMultiple), label: 'العملاء'),
              BottomNavigationBarItem(
                  icon: HugeIcon(icon: HugeIcons.strokeRoundedReceipt), label: 'الطلبات'),
              BottomNavigationBarItem(
                  icon: HugeIcon(icon: HugeIcons.strokeRoundedWarehouse),
                  label: 'المخزون'),
              BottomNavigationBarItem(
                  icon: HugeIcon(icon: HugeIcons.strokeRoundedBarChart),
                  label: 'التقارير'),
              BottomNavigationBarItem(
                  icon: HugeIcon(icon: HugeIcons.strokeRoundedSettings01), label: 'الإعدادات'),
            ],
          ),
        ),
      ),
    );
  }
}
