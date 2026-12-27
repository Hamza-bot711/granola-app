// إشعارات الجهاز — flutter_local_notifications (حزمة مجانية).
// أربع حالات (اعتماد حمزة 2026-12-27):
//   1. المخزون: صنف تحت الحد الأدنى.
//   2. الطلبات: إشعار عند تسجيل طلب جديد + الطلبات غير الموصّلة.
//   3. متابعة المدفوعات: تذكير بالمتبقي/المتأخر على الطلبات.
//   4. تسليم الطلبات: تنبيه عند جهوزية طلب للتسليم أو تسليمه.
// فحص يومي واحد مجدول (9:00 صباحاً) + فحص فوري عند الإقلاع ومن الإعدادات.
// صلاحيات Android 13+ (POST_NOTIFICATIONS) تُطلب عند التهيئة.

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'calculator.dart';
import 'models.dart';
import 'store.dart';

/// وصف إشعار مبني — منطق نقي قابل للاختبار بلا منصة.
class AlertSpec {
  final String title;
  final String body;
  const AlertSpec(this.title, this.body);
}

/// يبني التنبيهات من حالة المخزن مع احترام التفعيلات في Settings.
List<AlertSpec> buildAlerts(AppStore store, Settings settings) {
  final out = <AlertSpec>[];
  if (settings.notifyLowStock) {
    for (final i in store.lowStock) {
      out.add(
        AlertSpec(
          'مخزون منخفض: ${i.name}',
          'بقي ${fmt(i.stock, 0)} ${i.unit} — الحد الأدنى ${fmt(i.minStock, 0)}',
        ),
      );
    }
  }
  if (settings.notifyOrders) {
    final undelivered = store.orders
        .where((o) => o.status != OrderStatus.delivered)
        .toList();
    if (undelivered.isNotEmpty) {
      out.add(
        AlertSpec(
          'طلبات لم تُوصَّل',
          '${undelivered.length} طلب بانتظار التسليم — راجع شاشة الطلبات',
        ),
      );
    }
  }
  if (settings.notifyPayments) {
    final due = store.orders.where((o) => o.remaining > 0).toList();
    if (due.isNotEmpty) {
      final total = due.fold(0.0, (s, o) => s + o.remaining);
      out.add(
        AlertSpec(
          'أرصدة مستحقة على العملاء',
          'باقي ${fmtInt(total)} ريال على ${due.length} طلب — ذكّر بالمدفوعات',
        ),
      );
    }
  }
  if (settings.notifyDelivery) {
    final ready = store.orders
        .where((o) => o.status == OrderStatus.ready)
        .toList();
    if (ready.isNotEmpty) {
      out.add(
        AlertSpec(
          'جاهزة للتسليم',
          '${ready.length} طلب جاهز للتسليم الآن',
        ),
      );
    }
  }
  return out;
}

/// وقت الفحص اليومي التالي عند [hour] صباحاً — منطق نقي قابل للاختبار.
/// إن كان الوقت الحالي قبل [hour] اليوم → اليوم، وإلا → غداً.
DateTime nextDailyCheck(DateTime now, {int hour = 9}) {
  final today = DateTime(now.year, now.month, now.day, hour);
  return now.isBefore(today) ? today : today.add(const Duration(days: 1));
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool get isInitialized => _initialized;

  static const String _channelId = 'habba_alerts';
  static const String _channelName = 'تنبيهات حَبّة';

  static const AndroidNotificationChannel _channel =
      AndroidNotificationChannel(
    _channelId,
    _channelName,
    description: 'مخزون منخفض، طلبات، مدفوعات، تسليم',
    importance: Importance.high,
  );

  NotificationDetails get _details => NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channel.description,
      importance: Importance.high,
    ),
  );

  /// التهيئة عند الإقلاع: قناة الإشعارات + صلاحية Android 13+
  /// (POST_NOTIFICATIONS) + جدولة الفحص اليومي. لا تكسر الإقلاع أبداً.
  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Aden'));
      } catch (_) {
        // منطقة زمنية غير معروفة: الوقت المحلي يكفي.
      }
      const initSettings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      await _plugin.initialize(settings: initSettings);
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(_channel);
      await android?.requestNotificationsPermission();
      _initialized = true;
      await scheduleDailyCheck();
    } catch (_) {
      // منصة بلا دعم (ويب/اختبار): الإشعارات اختيارية.
      _initialized = false;
    }
  }

  Future<void> _show(int id, String title, String body) async {
    if (!_initialized) return;
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _details,
      );
    } catch (_) {}
  }

  /// فحص فوري: يبني التنبيهات من الحالة ويعرض إشعاراً مجمّعة.
  Future<void> checkAndNotify(AppStore store) async {
    if (!_initialized) return;
    final alerts = buildAlerts(store, store.settings);
    if (alerts.isEmpty) return;
    final first = alerts.first;
    final body = alerts.length == 1
        ? first.body
        : '${first.body} (+${alerts.length - 1} تنبيه آخر)';
    await _show(1, first.title, body);
  }

  /// إشعار فوري عند تسجيل طلب جديد.
  Future<void> notifyNewOrder(String customerName, String summary) =>
      _show(100, 'طلب جديد', '$customerName — $summary');

  /// إشعار فوري عند تغيير حالة الطلب (جديد/جاهز/تم التسليم).
  Future<void> notifyOrderStatus(
    OrderStatus status,
    String customerName,
  ) {
    switch (status) {
      case OrderStatus.newOrder:
        return _show(101, 'طلب جديد', customerName);
      case OrderStatus.ready:
        return _show(
          102,
          'جاهز للتسليم',
          '$customerName — بانتظار التوصيل',
        );
      case OrderStatus.delivered:
        return _show(103, 'تم التسليم', '$customerName — أُنجز الطلب');
    }
  }

  /// فحص يومي واحد مجدول — 9:00 صباحاً بالتوقيت المحلي، يتكرر يومياً.
  Future<void> scheduleDailyCheck() async {
    if (!_initialized) return;
    try {
      final next = nextDailyCheck(DateTime.now());
      await _plugin.zonedSchedule(
        id: 200,
        scheduledDate: tz.TZDateTime.from(next, tz.local),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        title: 'فحص حَبّة اليومي',
        body: 'افتح التطبيق لمراجعة التنبيهات: مخزون، طلبات، مدفوعات، تسليم',
      );
    } catch (_) {}
  }
}