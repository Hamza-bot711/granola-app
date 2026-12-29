// اختبارات الإصلاحات (1–10): عرض الطلبات بلا عملاء، حمولة المزامنة
// toSyncJson، البحث الآمن عن الوصفات والعبوات، حقول العميل المضمّنة في
// OrderItem.fromJson، بطاقة الطلب لمعرّفات مجهولة، الحاسبة (سعر الزيت
// وخيارات المحرّك)، تذكيرات المعرّف القصير، وشاشة تفاصيل العميل.
// ملاحظة: mergeCustomers يستدعي _persist() ← save() ← Hive،
// فلا بد من Hive.init بمسار مؤقت قبل فتح الصندوق (وإلا خطأ
// HiveError غير ملتقط في منطقة الاختبار) — نفس نمط store_test.dart.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:granola_app/calculator.dart';
import 'package:granola_app/models.dart';
import 'package:granola_app/screens/customer_detail.dart';
import 'package:granola_app/screens/orders_screen.dart';
import 'package:granola_app/store.dart';
import 'package:hive_flutter/hive_flutter.dart';

AppStore _seededStoreWithCustomer() {
  final store = AppStore();
  final c = store.addCustomer('أم خالد', '771234567', 'صنعاء — حي الروضة');
  store.addOrder(
    customerId: c.id,
    recipeId: 'plain',
    packageId: 'round',
    qty: 2,
    paid: 4000,
    sellTotal: 12000,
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

Future<void> _pumpCustomerDetail(
  WidgetTester tester,
  AppStore store,
  Customer customer,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: CustomerDetailScreen(store: store, customer: customer),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  // Hive يحتاج مساراً قبل فتح الصندوق (نمط store_test.dart).
  late Directory tmpDir;

  setUpAll(() async {
    tmpDir = await Directory.systemTemp.createTemp('habba_fixes_test');
    Hive.init(tmpDir.path);
  });

  tearDownAll(() async {
    await Hive.deleteFromDisk();
  });

  testWidgets(
    'تبويب الطلبات يعرض بطاقتي طلب حتى عند غياب العملاء (إصلاح 1)',
    (tester) async {
      final store = AppStore();
      final r = store.recipes.first;
      final p = store.packages.first;
      store.addOrder(
        customerId: '',
        recipeId: r.id,
        packageId: p.id,
        qty: 1,
        paid: 2000,
        sellTotal: 6000,
      );
      store.addOrder(
        customerId: '',
        recipeId: r.id,
        packageId: p.id,
        qty: 2,
        paid: 4000,
        sellTotal: 12000,
      );

      expect(store.customers, isEmpty);
      expect(store.orders.length, 2);

      await _pumpOrders(tester, store);

      expect(find.textContaining('لا عملاء بعد'), findsNothing);
      expect(find.widgetWithText(Tab, 'الكل (2)'), findsOneWidget);
      expect(find.textContaining('دفع:'), findsNWidgets(2));
      expect(find.textContaining('بيع 6,000'), findsOneWidget);
      expect(find.textContaining('بيع 12,000'), findsOneWidget);
    },
  );

  test(
    'toSyncJson يحذف id وnotes ويرسل status كنص بينما toJson يحفظها محلياً',
    () {
      final now = DateTime.utc(2026, 12, 29);
      final order = OrderItem(
        id: 'o123456',
        customerId: 'c1',
        recipeId: 'plain',
        packageId: 'round',
        qty: 2,
        sellTotal: 12000,
        paid: 3000,
        deliveryCost: 500,
        status: OrderStatus.newOrder,
        createdAt: now,
        source: 'manual',
        notes: 'ملاحظة محلية',
        customerName: 'أم خالد',
        customerLocation: 'صنعاء',
        customerPhone: '771234567',
      );

      final orderSync = order.toSyncJson();
      expect(orderSync.containsKey('id'), isFalse);
      expect(orderSync.containsKey('notes'), isFalse);
      expect(orderSync['status'], isA<String>());
      expect(orderSync['status'], 'new');
      expect(OrderItem.statusSyncName(OrderStatus.newOrder), 'new');
      expect(OrderStatus.newOrder.syncName, 'new');

      order.status = OrderStatus.ready;
      expect(order.toSyncJson()['status'], 'ready');
      expect(OrderItem.statusSyncName(OrderStatus.ready), 'ready');
      expect(OrderStatus.ready.syncName, 'ready');

      order.status = OrderStatus.delivered;
      expect(order.toSyncJson()['status'], 'delivered');
      expect(OrderItem.statusSyncName(OrderStatus.delivered), 'delivered');
      expect(OrderStatus.delivered.syncName, 'delivered');

      final orderLocal = order.toJson();
      expect(orderLocal['id'], 'o123456');
      expect(orderLocal['notes'], 'ملاحظة محلية');

      final customer = Customer(
        id: 'c1',
        name: 'أم خالد',
        phone: '771234567',
        location: 'صنعاء',
        notes: 'عميلة دائمة',
      );
      final customerSync = customer.toSyncJson();
      expect(customerSync.containsKey('id'), isFalse);
      expect(customerSync.containsKey('notes'), isFalse);
      expect(customerSync['name'], 'أم خالد');
      expect(customerSync['phone'], '771234567');
      expect(customerSync['location'], 'صنعاء');

      final customerLocal = customer.toJson();
      expect(customerLocal['id'], 'c1');
      expect(customerLocal['notes'], 'عميلة دائمة');

      final invoice = Invoice(
        id: 'i1',
        ingredientId: 'oats',
        supplier: 'مورد الشوفان',
        qty: 500,
        totalPrice: 4500,
        date: now,
      );
      expect(invoice.toSyncJson().containsKey('id'), isFalse);
      expect(invoice.toJson()['id'], 'i1');

      final payment = Payment(
        id: 'p1',
        orderId: 'o123456',
        amount: 3000,
        date: now,
        method: 'نقدي',
      );
      expect(payment.toSyncJson().containsKey('id'), isFalse);
      expect(payment.toJson()['id'], 'p1');
    },
  );

  test(
    'recipeByIdOrNull وpackageByIdOrNull يرجعان null للفارغ والوصفة الصحيحة لـ plain',
    () {
      final store = AppStore();
      expect(store.recipeByIdOrNull(''), isNull);
      expect(store.recipeByIdOrNull('missing-id'), isNull);
      expect(store.packageByIdOrNull(''), isNull);
      expect(store.packageByIdOrNull('missing-id'), isNull);

      final plain = store.recipeByIdOrNull('plain');
      expect(plain, isNotNull);
      expect(plain?.id, 'plain');
      expect(plain?.name, 'سادة');
    },
  );

  test(
    'OrderItem.fromJson يقرأ حقول العميل المضمّنة (customerName/customerLocation/phone)',
    () {
      final fromPhoneKey = OrderItem.fromJson({
        'id': 'o-wa-1',
        'customerName': 'أم سارة',
        'customerLocation': 'صنعاء — حدة',
        'phone': '777112233',
        'qty': 1,
        'sellTotal': 6000,
        'status': 'new',
      });
      expect(fromPhoneKey.customerName, 'أم سارة');
      expect(fromPhoneKey.customerLocation, 'صنعاء — حدة');
      expect(fromPhoneKey.customerPhone, '777112233');

      final fromCustomerPhoneKey = OrderItem.fromJson({
        'id': 'o-wa-2',
        'customerName': 'أبو عمر',
        'customerLocation': 'تعز — الجملة',
        'customerPhone': '771998877',
      });
      expect(fromCustomerPhoneKey.customerName, 'أبو عمر');
      expect(fromCustomerPhoneKey.customerLocation, 'تعز — الجملة');
      expect(fromCustomerPhoneKey.customerPhone, '771998877');
    },
  );

  testWidgets(
    'بطاقة الطلب تعرض «—» للوصفة والعبوة عند مجهولية معرّفاتهما',
    (tester) async {
      final store = AppStore();
      final c = store.addCustomer('أم خالد', '771234567', 'صنعاء — حي الروضة');
      store.orders.add(
        OrderItem(
          id: 'o-unknown-refs',
          customerId: c.id,
          recipeId: 'missing-id',
          packageId: 'missing-id',
          qty: 1,
          sellTotal: 6000,
          paid: 0,
          createdAt: DateTime.now(),
        ),
      );

      await _pumpOrders(tester, store);

      expect(find.text('أم خالد — —'), findsOneWidget);
      expect(find.text('— × 1 — بيع 6,000'), findsOneWidget);
      expect(find.textContaining('—'), findsWidgets);
      expect(find.textContaining('سادة'), findsNothing);
      expect(find.textContaining('عبوة دائرية'), findsNothing);
    },
  );

  test(
    'الحاسبة تحترم سعر الزيت في prices وخيارات المحرّك للزبيب تشمل الزبيب ودبس التمر',
    () {
      final recipes = defaultRecipes();
      final plain = recipes.firstWhere((r) => r.id == 'plain');
      final raisin = recipes.firstWhere((r) => r.id == 'raisin');

      final defaultCalc = calculateBatch(recipe: plain, oatsGrams: 50);
      final customOilCalc = calculateBatch(
        recipe: plain,
        oatsGrams: 50,
        prices: const {'oil': 30.0},
      );

      expect(customOilCalc.factor, closeTo(1.0, 0.001));
      expect(customOilCalc.grams['oil'], closeTo(30.0, 0.001));
      expect(customOilCalc.costs['oil'], closeTo(30 * 30.0, 0.001));
      expect(
        customOilCalc.costs['oil'],
        isNot(closeTo(30 * oilPricePerMl, 0.01)),
      );
      expect(
        customOilCalc.totalCost - defaultCalc.totalCost,
        closeTo(30 * (30.0 - oilPricePerMl), 0.01),
      );

      final options = driverOptions(raisin);
      final optionIds = options.map((o) => o.id).toList();
      expect(optionIds, contains('oil'));
      expect(optionIds, contains('raisin'));
      expect(optionIds, contains('date_molasses'));
      expect(
        optionIds.length,
        baseIngredients.length + 1 + raisin.flavour.length,
      );
    },
  );

  test('reminders() لا ترمي استثناءً لطلب بمعرّف قصير مثل o1 (إصلاح 10أ)', () {
    final store = AppStore();
    store.orders.add(
      OrderItem(
        id: 'o1',
        customerId: '',
        recipeId: 'plain',
        packageId: 'round',
        qty: 1,
        sellTotal: 6000,
        paid: 0,
        createdAt: DateTime.now(),
      ),
    );

    late List<String> list;
    expect(() => list = store.reminders(), returnsNormally);
    expect(list.any((msg) => msg.contains('(طلب o1)')), isTrue);
  });

  testWidgets(
    'CustomerDetailScreen تعرض اسم العميل وموقعه وهاتفه وإجمالياته',
    (tester) async {
      final store = _seededStoreWithCustomer();
      final customer = store.customers.first;

      await _pumpCustomerDetail(tester, store, customer);

      expect(find.text('أم خالد'), findsWidgets);
      expect(find.text('صنعاء — حي الروضة'), findsOneWidget);
      expect(find.text('771234567'), findsOneWidget);
      expect(find.text('إجمالي المدفوع'), findsOneWidget);
      expect(find.text('إجمالي المتبقي'), findsOneWidget);
      expect(find.text('إجمالي المبيعات'), findsOneWidget);
      expect(find.text('4,000 ريال'), findsWidgets);
      expect(find.text('8,000 ريال'), findsWidgets);
      expect(find.text('12,000 ريال'), findsWidgets);
    },
  );
}
