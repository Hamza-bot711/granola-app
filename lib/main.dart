// تطبيق حَبّة — سناك صحي خالٍ من المضافات
// حاسبة، وصفات، عبوات، عملاء، طلبات، مخزون، تقارير، إشعارات
// عربي RTL بالكامل. الخطة الكاملة: ../granola-app-full-plan.md
// الأسعار: ../granola-pricing.md (فواتير 27 ديسمبر 2026)

import 'dart:async';

import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:hugeicons/hugeicons.dart';

import 'appwrite_config.dart';
import 'notifications.dart';
import 'product_images.dart';
import 'screens.dart';
import 'store.dart';
import 'sync_manager.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // الخط مضمّن كأصل في التطبيق — لا تحميل من الإنترنت عند التشغيل.
  GoogleFonts.config.allowRuntimeFetching = false;
  // الحفظ المحلي: Hive box في مستندات التطبيق — البيانات تنجو من
  // إعادة التشغيل. initFlutter قد يفشل على الويب/الاختبار — نتجاهله.
  try {
    await Hive.initFlutter();
  } catch (_) {}
  // Load any product images Hamza saved earlier (offline, local).
  try {
    await ProductImageStore.instance.load();
  } catch (_) {}
  // تحميل الحالة المحفوظة قبل رسم الواجهة (أول تشغيل: الافتراضيات).
  final store = AppStore();
  await store.load();
  // إشعارات الجهاز: تهيئة (قناة + صلاحية Android 13+) + فحص فوري واحد
  // عند الإقلاع + جدولة الفحص اليومي. لا تكسر الإقلاع أبداً.
  await NotificationService.instance.init();
  await NotificationService.instance.checkAndNotify(store);
  runApp(HabbaApp(store: store));
}

class HabbaApp extends StatefulWidget {
  const HabbaApp({super.key, this.store, this.syncOnOpen = true});

  /// مخزن جاهز (محمّل من الذاكرة المحلية). عند غيابه (الاختبارات)
  /// تُنشأ الحالة افتراضيات في الذاكرة.
  final AppStore? store;

  /// مزامنة عند الفتح (سحب الطلبات من Appwrite). الاختبارات الذهبية
  /// تمرر false حتى لا تتأثر لقطاتها ببيانات Appwrite الحية.
  final bool syncOnOpen;

  @override
  State<HabbaApp> createState() => _HabbaAppState();
}

class _HabbaAppState extends State<HabbaApp> with WidgetsBindingObserver {
  late final AppStore store = widget.store ?? AppStore();
  late bool _storeReady;
  bool _showSplash = true;
  int _index = 0;
  Timer? _syncTimer;
  bool _syncInFlight = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _storeReady = widget.store != null;
    if (widget.store == null) {
      store.load().then((_) {
        if (mounted) setState(() => _storeReady = true);
      });
    }
    // مزامنة عند الفتح: سحب طلبات واتساب من Appwrite (granola/Granola/orders)
    // في الخلفية فور الإقلاع — لا تحجب الإطار الأول، وتُعيد رسم الواجهة
    // عند الانتهاء حتى تظهر الطلبات المسحوبة (بما فيها الطلب التجريبي).
    if (widget.syncOnOpen && AppwriteConfig.isConfigured) {
      SyncManager(store).syncAll().then((_) {
        if (mounted) setState(() {});
      });
    }
    // مزامنة دورية كل 60 ثانية (دون تداخل) عند تفعيل Appwrite.
    _syncTimer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => _runAutoSync(),
    );
    // الوضع الليلي: استرجاع التفضيل المحفوظ + الاستماع للتبديل.
    habbaThemeMode.addListener(_onThemeModeChanged);
    _loadThemeMode();
  }

  Future<void> _runAutoSync() async {
    if (!AppwriteConfig.isConfigured || _syncInFlight) return;
    _syncInFlight = true;
    try {
      await SyncManager(store).syncAll();
    } finally {
      _syncInFlight = false;
      if (mounted) setState(() {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _runAutoSync();
    }
  }

  void _onThemeModeChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadThemeMode() async {
    try {
      final box = await Hive.openBox('habba_prefs');
      final saved = box.get('themeMode') as String?;
      habbaThemeMode.value =
          saved == 'dark' ? ThemeMode.dark : ThemeMode.light;
    } catch (_) {}
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    habbaThemeMode.removeListener(_onThemeModeChanged);
    super.dispose();
  }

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

  // Bottom nav has 5 items only; page indices they map to:
  // الرئيسية 0، الحاسبة 1، الوصفات 2، الطلبات 5، التقارير 7.
  static const _navPages = [0, 1, 2, 5, 7];

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(store: store, onNavigate: (i) => setState(() => _index = i)),
      CalculatorScreen(store: store),
      RecipesScreen(store: store),
      PackagesScreen(store: store),
      CustomersScreen(store: store),
      OrdersScreen(store: store),
      InventoryScreen(store: store),
      ReportsScreen(store: store, onNavigate: (i) => setState(() => _index = i)),
      SettingsScreen(store: store),
    ];
    final navIndex = _navPages.indexOf(_index);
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
      darkTheme: habbaDarkTheme(),
      themeMode: habbaThemeMode.value,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: _showSplash
            ? SplashScreen(
                onDone: () {
                  if (mounted) setState(() => _showSplash = false);
                },
              )
            : Scaffold(
                appBar: AppBar(
                  title: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/logo-habba-white.png',
                        width: 38,
                        height: 38,
                        fit: BoxFit.contain,
                        cacheWidth: 114, // 3× — فك ترميز أصغر عند التمرير.
                        errorBuilder: (c, e, s) => const Text(
                          'حَبّة',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: HabbaColors.cream,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(_titles[_index]),
                    ],
                  ),
                ),
                body: !_storeReady
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: HabbaColors.gold,
                        ),
                      )
                    : PageTransitionSwitcher(
                        duration: const Duration(milliseconds: 350),
                        transitionBuilder:
                            (child, animation, secondaryAnimation) =>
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
                bottomNavigationBar: BottomNavigationBar(
                  currentIndex: navIndex < 0 ? 0 : navIndex,
                  onTap: (i) => setState(() => _index = _navPages[i]),
                  // 5 عناصر فقط، في RTL يظهر أول عنصر على اليمين تلقائياً:
                  // الرئيسية يميناً، ثم الحاسبة، الوصفات، الطلبات، التقارير يساراً.
                  items: const [
                    BottomNavigationBarItem(
                      icon: HugeIcon(icon: HugeIcons.strokeRoundedHome01),
                      label: 'الرئيسية',
                    ),
                    BottomNavigationBarItem(
                      icon: HugeIcon(icon: HugeIcons.strokeRoundedCalculator01),
                      label: 'الحاسبة',
                    ),
                    BottomNavigationBarItem(
                      icon: HugeIcon(icon: HugeIcons.strokeRoundedCookingPot),
                      label: 'الوصفات',
                    ),
                    BottomNavigationBarItem(
                      icon: HugeIcon(icon: HugeIcons.strokeRoundedReceipt),
                      label: 'الطلبات',
                    ),
                    BottomNavigationBarItem(
                      icon: HugeIcon(icon: HugeIcons.strokeRoundedBarChart),
                      label: 'التقارير',
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
