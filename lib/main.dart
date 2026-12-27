// تطبيق القرانولا — حاسبة، وصفات، عبوات، عملاء، طلبات، مخزون، تقارير، إشعارات
// عربي RTL بالكامل. الخطة الكاملة: ../granola-app-full-plan.md
// الأسعار: ../granola-pricing.md (فواتير 27 ديسمبر 2026)

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'screens.dart';
import 'store.dart';

void main() {
  runApp(const GranolaApp());
}

class GranolaApp extends StatefulWidget {
  const GranolaApp({super.key});
  @override
  State<GranolaApp> createState() => _GranolaAppState();
}

class _GranolaAppState extends State<GranolaApp> {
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
      title: 'تطبيق القرانولا',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF0A2A34),
            primary: const Color(0xFF0A2A34)),
        useMaterial3: true,
      ),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(
            title: Text(_titles[_index]),
            backgroundColor: const Color(0xFF0A2A34),
            foregroundColor: Colors.white,
          ),
          body: pages[_index],
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _index,
            type: BottomNavigationBarType.fixed,
            selectedItemColor: const Color(0xFF0A2A34),
            unselectedItemColor: Colors.grey,
            onTap: (i) => setState(() => _index = i),
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.home), label: 'الرئيسية'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.calculate), label: 'الحاسبة'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.restaurant_menu), label: 'الوصفات'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.inventory_2), label: 'العبوات'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.people), label: 'العملاء'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.receipt_long), label: 'الطلبات'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.warehouse), label: 'المخزون'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.bar_chart), label: 'التقارير'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.settings), label: 'الإعدادات'),
            ],
          ),
        ),
      ),
    );
  }
}
