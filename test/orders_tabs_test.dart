// اختبارات نافذة الطلبات الجديدة: تبويبات واحدة (الكل/جديد/جاهز/تم التوصيل)
// + بطاقة الطلب بالحقول الخمسة + تسامح OrderItem.fromJson مع صفوف Appwrite.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:granola_app/models.dart';
import 'package:granola_app/screens/orders_screen.dart';
import 'package:granola_app/store.dart';

AppStore _seededStore() {
  final store = AppStore();
  final c = store.addCustomer('أم خالد', '771234567', 'صنعاء — حي الروضة');
  final r = store.recipes.first;
  final p = store.packages.first;
  // طلب جاهز بدفع جزئي: 6000 بيعاً، 3000 مدفوعاً.
  store.addOrder(
    customerId: c.id,
    recipeId: r.id,
    packageId: p.id,
    qty: 2,
    paid: 3000,
    sellTotal: 6000,
  );
  store.setOrderStatus(store.orders.first, OrderStatus.ready);
  // طلب جديد غير مدفوع (البيع = سعر العبوة 6000 × 1).
  store.addOrder(
    customerId: c.id,
    recipeId: r.id,
    packageId: p.id,
    qty: 1,
    paid: 0,
  );
  return store;
}

Future<void> _pumpOrders(WidgetTester tester, AppStore store) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: OrdersScreen(store: store)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('نافذة الطلبات = TabBar واحدة بعدّادات لكل حالة', (tester) async {
    final store = _seededStore();
    await _pumpOrders(tester, store);
    expect(find.widgetWithText(Tab, 'الكل (2)'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'جديد (1)'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'جاهز (1)'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'تم التوصيل (0)'), findsOneWidget);
    // تبويبات واحدة = TabBarView بأربعة تبويبات (سحب/أسهم + ضغط/خيارات).
    expect(tester.widget<TabBarView>(find.byType(TabBarView)).children.length, 4);
  });

  testWidgets('التنقل بالضغط: «جاهز» ينقل التبويب النشط إلى فهرس 2', (tester) async {
    final store = _seededStore();
    await _pumpOrders(tester, store);
    // سياقTABBar داخل DefaultTabController — من Outside لا يجده.
    final controller = DefaultTabController.of(
      tester.element(find.byType(TabBar)),
    );
    expect(controller.index, 0);
    await tester.tap(find.widgetWithText(Tab, 'جاهز (1)'));
    await tester.pumpAndSettle();
    expect(controller.index, 2);
    // محتوى التبويب الجاهز ظاهر: طلب «جاهز» بدفع 3,000.
    expect(find.text('دفع: 3,000 — باقي: 3,000'), findsWidgets);
  });

  testWidgets('بطاقة الطلب تعرض الحقول الخمسة', (tester) async {
    final store = _seededStore();
    await _pumpOrders(tester, store);
    final o = store.orders.first; // جاهز: دفع 3000 من 6000.
    // 1) اسم الزبون.
    expect(find.textContaining('أم خالد'), findsWidgets);
    // 2) الموقع (عنوان الزبون).
    expect(find.textContaining('الموقع: صنعاء'), findsWidgets);
    // 3) كم دفع + 4) كم باقي له.
    expect(find.text('دفع: 3,000 — باقي: 3,000'), findsWidgets);
    expect(find.text('دفع: 0 — باقي: 6,000'), findsWidgets);
    // 5) وش طلبه: الوصفة + العبوة × الكمية.
    expect(find.textContaining('× ${o.qty}'), findsWidgets);
  });

  group('OrderItem.fromJson — تسامح مع صفوف Appwrite', () {
    test('status نصي «test» → جديد (لا كسر)', () {
      final o = OrderItem.fromJson({
        'id': '6b336d4a0027dffc3448',
        'qty': 1,
        'sellTotal': 6000,
        'status': 'test',
        'source': 'test',
      });
      expect(o.status, OrderStatus.newOrder);
      expect(o.qty, 1);
      expect(o.sellTotal, 6000);
      expect(o.customerId, '');
      expect(o.recipeId, '');
    });

    test('status رقمي → الفهرس المطابق', () {
      final o = OrderItem.fromJson({
        'id': 'x',
        'status': 2,
        'createdAt': '2026-12-29T00:00:00.000Z',
      });
      expect(o.status, OrderStatus.delivered);
    });

    test('تاريخ مفقود/تالف → الآن بلا رمي', () {
      final o = OrderItem.fromJson({'id': 'x', 'createdAt': 'مش/تالف'});
      expect(o.createdAt, isA<DateTime>());
    });
  });
}