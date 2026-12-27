// اختبارات الإشعارات — منطق الجدولة والبناء (نقي، بلا منصة).
// إشعار جهاز فعلي على الجهاز يُثبت بالبناء؛ هنا يُثبت المنطق.
import 'package:flutter_test/flutter_test.dart';
import 'package:granola_app/models.dart';
import 'package:granola_app/notifications.dart';
import 'package:granola_app/store.dart';

void main() {
  group('buildAlerts — المنطق النقي', () {
    test('مخزون منخفض → تنبيه بالمكوّن والباقي', () {
      final store = AppStore();
      store.ingredientById('almond')!.stock = 50; // الحد الأدنى 100
      final alerts = buildAlerts(store, store.settings);
      final stockAlert = alerts.where((a) => a.title.contains('لوز')).toList();
      expect(stockAlert, hasLength(1));
      expect(stockAlert.first.body, contains('50'));
      expect(stockAlert.first.body, contains('الحد الأدنى'));
    });

    test('التفعيلات تحترم: إطفاء مخزون منخفض → لا تنبيه مخزون', () {
      final store = AppStore();
      store.ingredientById('almond')!.stock = 50;
      store.settings
        ..notifyLowStock = false
        ..notifyOrders = false
        ..notifyPayments = false
        ..notifyDelivery = false;
      expect(buildAlerts(store, store.settings), isEmpty);
    });

    test('طلبات غير موصلة → تنبيه بعدد الطلبات', () {
      final store = AppStore();
      final c1 = store.addCustomer('عميل ١', '', '');
      final c2 = store.addCustomer('عميل ٢', '', '');
      store.addOrder(
        customerId: c1.id,
        recipeId: 'plain',
        packageId: 'round',
        qty: 1,
        paid: 0,
      );
      store.addOrder(
        customerId: c2.id,
        recipeId: 'plain',
        packageId: 'round',
        qty: 1,
        paid: 0,
      );
      final alerts = buildAlerts(store, store.settings);
      final orderAlert = alerts
          .where((a) => a.title == 'طلبات لم تُوصَّل')
          .toList();
      expect(orderAlert, hasLength(1));
      expect(orderAlert.first.body, contains('2'));
    });

    test('طلب مستلم → لا يدخل تنبيهات غير الموصّل', () {
      final store = AppStore();
      final c = store.addCustomer('عميل', '', '');
      final o = store.addOrder(
        customerId: c.id,
        recipeId: 'plain',
        packageId: 'round',
        qty: 1,
        paid: 0,
      );
      store.setOrderStatus(o, OrderStatus.delivered);
      final alerts = buildAlerts(store, store.settings);
      expect(alerts.where((a) => a.title == 'طلبات لم تُوصَّل'), isEmpty);
    });

    test('أرصدة مستحقة → تنبيه بالاجمالي وعدد الطلبات', () {
      final store = AppStore();
      final c = store.addCustomer('عميل', '', '');
      store.addOrder(
        customerId: c.id,
        recipeId: 'plain',
        packageId: 'round', // بيع 6000
        qty: 1,
        paid: 2000, // باقي 4000
      );
      final alerts = buildAlerts(store, store.settings);
      final payAlert = alerts
          .where((a) => a.title == 'أرصدة مستحقة على العملاء')
          .toList();
      expect(payAlert, hasLength(1));
      expect(payAlert.first.body, contains('4,000'));
    });

    test('طلب جاهز → تنبيه جهوزية للتسليم', () {
      final store = AppStore();
      final c = store.addCustomer('عميل', '', '');
      final o = store.addOrder(
        customerId: c.id,
        recipeId: 'plain',
        packageId: 'round',
        qty: 1,
        paid: 6000,
      );
      store.setOrderStatus(o, OrderStatus.ready);
      final alerts = buildAlerts(store, store.settings);
      final ready = alerts
          .where((a) => a.title == 'جاهزة للتسليم')
          .toList();
      expect(ready, hasLength(1));
      expect(ready.first.body, contains('1'));
    });

    test('حالة نظيفة → لا تنبيهات', () {
      final store = AppStore();
      expect(buildAlerts(store, store.settings), isEmpty);
    });
  });

  group('nextDailyCheck — منطق الجدولة اليومي', () {
    test('قبل التاسعة صباحاً → فحص اليوم التاسعة', () {
      final now = DateTime(2026, 12, 27, 7, 30);
      expect(nextDailyCheck(now), DateTime(2026, 12, 27, 9));
    });

    test('بعد التاسعة صباحاً → فحص غداً التاسعة', () {
      final now = DateTime(2026, 12, 27, 21, 15);
      expect(nextDailyCheck(now), DateTime(2026, 12, 28, 9));
    });

    test('تمام التاسعة → غداً (ليس قبلها)', () {
      final now = DateTime(2026, 12, 27, 9, 0);
      expect(nextDailyCheck(now), DateTime(2026, 12, 28, 9));
    });

    test('ساعة مخصصة تحترم', () {
      final now = DateTime(2026, 12, 27, 7, 30);
      expect(nextDailyCheck(now, hour: 8), DateTime(2026, 12, 27, 8));
    });
  });

  group('NotificationService — لا ينهار بلا منصة', () {
    test('init في بيئة اختبار (بلا Android) → no-op بلا استثناء', () async {
      await NotificationService.instance.init();
      // لم تُهيّأ المنصة → الإشعارات no-op.
      await NotificationService.instance.checkAndNotify(AppStore());
      await NotificationService.instance.notifyNewOrder('عميل', 'سادة × 1');
      await NotificationService.instance.notifyOrderStatus(
        OrderStatus.ready,
        'عميل',
      );
      expect(NotificationService.instance.isInitialized, isFalse);
    });
  });
}