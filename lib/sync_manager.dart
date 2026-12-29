// طبقة مزامنة Appwrite — SyncManager مع fallback ناعم.
// عند AppwriteConfig.isConfigured=false: الحالة disabled، لا شبكة، لا أخطاء
// عند الإقلاع. يُفعَّل بحقن المفتاح عبر --dart-define=APPWRITE_API_KEY.
// التدفق المعتمد (واتساب): حمزة يحوّل الأوردر إلى Muse، Muse يقيّده ويرفعه
// إلى Appwrite، والتطبيق ينزّله بالمزامنة (listDocuments) عند المزامنة.
//
// ترتيب المزامنة (إصلاح 2026-12-29، بتصميم Gemini Adaptive):
//   1) السحب أولاً (طلبات ثم عملاء) — فشل الدفع لا يمنع السحب أبداً.
//   2) الدفع بعد السحب، بنسخة مهيأة فقط (toSyncJson: بلا id/notes، وstatus
//      نصاً) — وكل سجل في try/catch مستقل، والأخطاء تُجمَع وتُعرض.
//   3) بلا catch صامت حول السحب: فشل السحب = state error + رسالة ظاهرة.

import 'package:appwrite/appwrite.dart';

import 'appwrite_config.dart';
import 'models.dart';
import 'store.dart';

enum SyncState { disabled, idle, syncing, synced, error }

/// نتيجة عملية مزامنة — state + رسالة عربية + عدّاد السجلات.
class SyncResult {
  final SyncState state;
  final String message;
  final int pushed;
  final int pulled;
  final int pulledCustomers;
  final List<String> errors;
  const SyncResult({
    required this.state,
    required this.message,
    this.pushed = 0,
    this.pulled = 0,
    this.pulledCustomers = 0,
    this.errors = const [],
  });
}

/// إعدادات اتصال Appwrite — قابلة للحقن في الاختبارات.
class AppwriteSettings {
  final String endpoint;
  final String projectId;
  final String apiKey;
  final String databaseId;
  const AppwriteSettings({
    required this.endpoint,
    required this.projectId,
    required this.apiKey,
    required this.databaseId,
  });

  /// القيم الحية من appwrite_config.dart (المفتاح يُحقن عبر
  /// --dart-define=APPWRITE_API_KEY؛ فارغ افتراضياً ⇒ غير مفعّلة).
  static const live = AppwriteSettings(
    endpoint: AppwriteConfig.endpoint,
    projectId: AppwriteConfig.projectId,
    apiKey: AppwriteConfig.apiKey,
    databaseId: AppwriteConfig.databaseId,
  );

  /// قاعدة «مفعّل» واحدة مع AppwriteConfig.isConfigured: معرّف مشروع
  /// ومفتاح غير فارغين وغير نائبين. (قبل إصلاح 2026-12-29 كانت القاعدة
  /// هنا أضعف — تكتفي بعدم النيابة — فتعتبر المفتاح الفارغ مفعّلاً
  /// بينما AppwriteConfig يعتبره غير مفعّل.)
  bool get isConfigured =>
      projectId.isNotEmpty &&
      projectId != 'YOUR_APPWRITE_PROJECT_ID' &&
      apiKey.isNotEmpty &&
      apiKey != 'YOUR_APPWRITE_API_KEY';
}

class SyncManager {
  SyncManager(this.store, {AppwriteSettings? settings})
    : _settings = settings ?? AppwriteSettings.live;

  final AppStore store;
  final AppwriteSettings _settings;

  SyncState _state = SyncState.idle;
  SyncState get state => _state;
  String lastMessage = '';

  bool get isEnabled => _settings.isConfigured;

  Client? _client;

  /// يبني العميل عند الحاجة فقط — لا يُلمس قبل أول مزامنة فعلية.
  Client get _clientLive {
    final c =
        _client ??
        Client(endPoint: _settings.endpoint)..setProject(_settings.projectId);
    _client = c;
    c.addHeader('X-Appwrite-Key', _settings.apiKey);
    return c;
  }

  static const _timeout = Duration(seconds: 30);
  static const _pullLimit = 100;

  /// سحب جدول العملاء ودمجه حسب معرّف الصف (row.$id).
  /// (تصميم Gemini: _syncCustomers — مُكيَّف: الدمج عبر
  /// AppStore.mergeCustomers، بلا notifyListeners لأن المخزن ليس
  /// ChangeNotifier؛ الواجهة تُعاد رسمها بـ setState بعد المزامنة.)
  Future<int> _pullCustomers(TablesDB db) async {
    final list = await db
        .listRows(
          databaseId: _settings.databaseId,
          tableId: 'customers',
          queries: [Query.limit(_pullLimit)],
        )
        .timeout(_timeout);
    final incoming = <Customer>[];
    for (final row in list.rows) {
      try {
        final data = Map<String, dynamic>.from(row.data);
        data['id'] ??= row.$id;
        incoming.add(Customer.fromJson(data));
      } catch (_) {
        // صف عميل تالف: تخطَّ ولا تكسر المزامنة.
      }
    }
    return store.mergeCustomers(incoming);
  }

  /// إنشاء عميل محلي لطلب مسحوب بلا عميل مطابق (تصميم حمزة: زبون
  /// واتساب جديد يُسجَّل أثناء الطلب نفسه).
  /// إن حمل الصف اسم/موقع/هاتفاً مضمّناً، يُنشأ العميل بها ويُربط الطلب به؛
  /// وإلا يبقى الطلب بلا عميل وتعرض بطاقته «—».
  void _ensureCustomerForOrder(OrderItem order) {
    if (order.customerId.trim().isNotEmpty &&
        store.customerById(order.customerId) != null) {
      return;
    }
    final name = order.customerName.trim();
    if (name.isEmpty) return;
    final c = Customer(
      id: order.customerId.trim().isNotEmpty
          ? order.customerId
          : 'c${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      phone: order.customerPhone.trim(),
      location: order.customerLocation.trim(),
    );
    store.customers.add(c);
    order.customerId = c.id;
  }

  /// مزامنة كاملة: سحب أولاً (طلبات ثم عملاء)، ثم دفع السجلات المحلية
  /// بنسخة مهيأة. فشل الدفع لا يمنع السحب أبداً.
  ///
  /// fallback ناعم: بلا إعداد → SyncState.disabled بلا شبكة ولا أخطاء.
  /// أي فشل سحب → SyncState.error مع رسالة ظاهرة — لا يرمي استثناءات.
  Future<SyncResult> syncAll() async {
    if (!_settings.isConfigured) {
      _state = SyncState.disabled;
      lastMessage =
          'المزامنة غير مفعّلة بعد — التطبيق يعمل محلياً كاملاً بلا إنترنت. '
          'الصق Project ID و API key في appwrite_config.dart للتفعيل.';
      return SyncResult(state: SyncState.disabled, message: lastMessage);
    }
    _state = SyncState.syncing;
    final errors = <String>[];

    // لقطة محلية قبل السحب (تحسين Neon): يُدفع من اللقطة لا من القوائم
    // الحيّة، حتى لا تُعاد الصفوف المسحوبة تواً في الدفع نفسه.
    final localOrders = List<OrderItem>.of(store.orders);
    final localCustomers = List<Customer>.of(store.customers);
    final localInvoices = List<Invoice>.of(store.invoices);
    final localPayments = List<Payment>.of(store.payments);

    // TablesDB هو API الحالي في appwrite 29 (Databases مهجور).
    final db = TablesDB(_clientLive);

    // ---- 1) السحب أولاً: الطلبات (أوردرات واتساب المرفوعة من Muse) ----
    var pulled = 0;
    var pulledCustomers = 0;
    try {
      final list = await db
          .listRows(
            databaseId: _settings.databaseId,
            tableId: 'orders',
            queries: [Query.limit(_pullLimit)],
          )
          .timeout(_timeout);
      var addedCustomers = false;
      for (final row in list.rows) {
        final exists = store.orders.any((o) => o.id == row.$id);
        if (exists) continue;
        try {
          final data = Map<String, dynamic>.from(row.data);
          // صف Appwrite لا يحمل 'id' داخل data (المعرّف في row.$id) —
          // نضعه كي يقرأ OrderItem.fromJson المعرّف ولا يرمي.
          data['id'] ??= row.$id;
          final order = OrderItem.fromJson(data);
          _ensureCustomerForOrder(order);
          if (order.customerId.trim().isNotEmpty &&
              store.customerById(order.customerId) != null) {
            addedCustomers = true;
          }
          store.orders.add(order);
          pulled++;
        } catch (_) {
          // سجل Appwrite تالف كلياً: تخطَّ ولا تكسر المزامنة.
        }
      }
      // ---- سحب العملاء (ليعرض الطلب اسم الزبون وموقعه الحقيقيين) ----
      try {
        pulledCustomers = await _pullCustomers(db);
      } catch (e) {
        errors.add('سحب العملاء فشل: $e');
      }
      if (pulled > 0 || pulledCustomers > 0 || addedCustomers) {
        await store.save();
      }
    } catch (e) {
      // فشل السحب ليس صامتاً بعد الآن: حالة خطأ ظاهرة.
      _state = SyncState.error;
      lastMessage = 'فشل سحب الطلبات من Appwrite: $e';
      return SyncResult(
        state: SyncState.error,
        message: lastMessage,
        pulled: pulled,
        pulledCustomers: pulledCustomers,
        errors: [...errors, lastMessage],
      );
    }

    // ---- 2) الدفع بعد السحب، بنسخة مهيأة، وكل سجل مستقل ----
    var pushed = 0;
    Future<void> pushOne(
      String tableId,
      String rowId,
      Map<String, dynamic> data,
    ) async {
      try {
        await db
            .upsertRow(
              databaseId: _settings.databaseId,
              tableId: tableId,
              rowId: rowId,
              data: data,
            )
            .timeout(_timeout);
        pushed++;
      } catch (e) {
        errors.add('دفع $tableId/$rowId فشل: $e');
      }
    }

    for (final o in localOrders) {
      await pushOne('orders', o.id, o.toSyncJson());
    }
    for (final c in localCustomers) {
      await pushOne('customers', c.id, c.toSyncJson());
    }
    for (final inv in localInvoices) {
      await pushOne('invoices', inv.id, inv.toSyncJson());
    }
    for (final p in localPayments) {
      await pushOne('payments', p.id, p.toSyncJson());
    }

    _state = SyncState.synced;
    lastMessage = errors.isEmpty
        ? 'تمت المزامنة: $pushed سجل ↑ / $pulled طلب ↓ / $pulledCustomers عميل ↓'
        : 'تم سحب $pulled طلب ↓ / $pulledCustomers عميل ↓، لكن الدفع فشل جزئياً (${errors.length} خطأ) — الطلبات المسحوبة ظاهرة، أعد المزامنة من الإعدادات.';
    return SyncResult(
      state: SyncState.synced,
      message: lastMessage,
      pushed: pushed,
      pulled: pulled,
      pulledCustomers: pulledCustomers,
      errors: errors,
    );
  }
}

/// بطاقة حالة المزامنة — تُستخدم في شاشة الإعدادات (موكأب f9).
String syncStateLabel(SyncState state) {
  switch (state) {
    case SyncState.disabled:
      return 'غير مربوط بعد';
    case SyncState.idle:
      return 'جاهز للمزامنة';
    case SyncState.syncing:
      return 'جارٍ المزامنة…';
    case SyncState.synced:
      return 'مزامنت';
    case SyncState.error:
      return 'خطأ في المزامنة';
  }
}
