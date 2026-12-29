// اختبارات إصلاحات 2026-12-29 (المزامنة، بطاقة الطلب، الحاسبة):
// بلا شبكة — وحدات خالصة على النماذج والمخزن.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:granola_app/calculator.dart';
import 'package:granola_app/models.dart';
import 'package:granola_app/screens/orders_screen.dart';
import 'package:granola_app/store.dart';

void main() {
  group('toSyncJson — نسخة المزامنة المهيأة', () {
    test('الطلب: بلا id/notes، وstatus نصاً', () {
      final o = OrderItem(
        id: 'o1',
        customerId: 'c1',
        recipeId: 'plain',
        packageId: 'round',
        qty: 2,
        sellTotal: 12000,
        status: OrderStatus.ready,
        createdAt: DateTime(2026, 12, 29),
        notes: 'ملاحظة محلية فقط',
      );
      final j = o.toSyncJson();
      expect(j.containsKey('id'), isFalse);
      expect(j.containsKey('notes'), isFalse);
      expect(j.containsKey('customerName'), isFalse);
      expect(j['status'], 'ready');
      expect(j['qty'], 2);
      expect(j['customerId'], 'c1');
    });

    test('العميل والفاتورة والدفعة: بلا id', () {
      final c = Customer(id: 'c1', name: 'أم خالد', location: 'صنعاء');
      expect(c.toSyncJson().containsKey('id'), isFalse);
      expect(c.toSyncJson()['name'], 'أم خالد');
      final p = Payment(
        id: 'p1',
        orderId: 'o1',
        amount: 3000,
        date: DateTime(2026, 12, 29),
      );
      expect(p.toSyncJson().containsKey('id'), isFalse);
    });

    test('statusSyncName: new/ready/delivered', () {
      expect(OrderItem.statusSyncName(OrderStatus.newOrder), 'new');
      expect(OrderItem.statusSyncName(OrderStatus.ready), 'ready');
      expect(OrderItem.statusSyncName(OrderStatus.delivered), 'delivered');
    });
  });

  group('OrderItem.fromJson — حقول الزبون المضمّنة', () {
    test('يقرأ customerName/customerLocation/phone من الصف', () {
      final o = OrderItem.fromJson({
        'id': '6b33af6a0039c6353d13',
        'qty': 2,
        'sellTotal': 12000,
        'status': 'test2',
        'customerName': 'أبو سام',
        'customerLocation': 'عدن',
        'customerPhone': '777654321',
      });
      expect(o.customerName, 'أبو سام');
      expect(o.customerLocation, 'عدن');
      expect(o.customerPhone, '777654321');
      expect(o.status, OrderStatus.newOrder);
    });
  });

  group('store — بحث متسامح بلا افتراضي مضلِّل', () {
    test('recipeByIdOrNull/packageByIdOrNull: null عند الغياب', () {
      final store = AppStore();
      expect(store.recipeByIdOrNull(''), isNull);
      expect(store.recipeByIdOrNull('nope'), isNull);
      expect(store.packageByIdOrNull(''), isNull);
      expect(store.recipeByIdOrNull('plain')?.name, 'سادة');
    });

    test('mergeCustomers: دمج بلا تكرار حسب المعرّف', () {
      final store = AppStore();
      final c = Customer(id: 'cX', name: 'أم خالد', location: 'صنعاء');
      expect(store.mergeCustomers([c]), 1);
      expect(store.mergeCustomers([c]), 0);
      expect(store.customers.length, 1);
    });
  });

  group('الحاسبة — المحرِّك أي مكوّن + سعر الزيت من المتجر', () {
    test('driverOptions تشمل الزبيب والزيت', () {
      final recipe = defaultRecipes().firstWhere((r) => r.id == 'raisin');
      final drivers = driverOptions(recipe);
      final ids = drivers.map((d) => d.id).toSet();
      expect(ids.contains('raisin'), isTrue);
      expect(ids.contains('date_molasses'), isTrue);
      expect(ids.contains('oil'), isTrue);
      expect(ids.contains('oats'), isTrue);
      final raisin = drivers.firstWhere((d) => d.id == 'raisin');
      expect(raisin.refGrams, 40);
    });

    test('سعر الزيت يؤخذ من prices عند توفره', () {
      final recipe = defaultRecipes().first;
      final calc = calculateBatch(
        recipe: recipe,
        oatsGrams: 50,
        prices: {'oil': 30.0},
      );
      // 30 مل × 30 = 900، لا 30 × 24.33 = 729.9
      expect(calc.costs['oil'], closeTo(900, 0.01));
    });
  });

  group('شاشة الطلبات — طلبات بلا عملاء تظهر', () {
    testWidgets('طلب بلا عميل يظهر ببطاقة «—» لا حالة فارغة', (
      tester,
    ) async {
      final store = AppStore();
      // طلب مسحوب بلا أي عميل محلي — كما في الطلبين التجريبيين.
      store.orders.add(
        OrderItem(
          id: '6b336d4a0027dffc3448',
          customerId: '',
          recipeId: '',
          packageId: '',
          qty: 1,
          sellTotal: 6000,
          createdAt: DateTime(2026, 12, 29),
          source: 'test',
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: OrdersScreen(store: store)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // الطلب ظاهر (لا «لا عملاء بعد»)، والحقول الغائبة «—».
      expect(find.textContaining('لا عملاء بعد'), findsNothing);
      expect(find.textContaining('—'), findsWidgets);
      expect(find.textContaining('بيع 6,000'), findsWidgets);
    });
  });
}
