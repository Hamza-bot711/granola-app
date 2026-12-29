// طبقة مزامنة Appwrite — SyncManager مع fallback ناعم.
// عند AppwriteConfig.isConfigured=false: الحالة disabled، لا شبكة، لا أخطاء
// عند الإقلاع. يتفعّل لاحقاً بلصق بيانات حمزة الحقيقية في appwrite_config.dart.
// التدفق المعتمد (واتساب): حمزة يحوّل الأوردر إلى Muse، Muse يقيّده ويرفعه
// إلى Appwrite، والتطبيق ينزّله بالمزامنة (listDocuments) عند المزامنة.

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
  const SyncResult({
    required this.state,
    required this.message,
    this.pushed = 0,
    this.pulled = 0,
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

  /// القيم الحية من appwrite_config.dart (عناصر نائبة حتى يلصق حمزة بياناته).
  static const live = AppwriteSettings(
    endpoint: AppwriteConfig.endpoint,
    projectId: AppwriteConfig.projectId,
    apiKey: AppwriteConfig.apiKey,
    databaseId: AppwriteConfig.databaseId,
  );

  bool get isConfigured =>
      projectId != 'YOUR_APPWRITE_PROJECT_ID' &&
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

  /// مزامنة كاملة: دفع السجلات المحلية (طلبات، عملاء، فواتير، مدفوعات)
  /// وسحب الطلبات من Appwrite (أوردرات واتساب عبر Muse) ودمجها.
  ///
  /// fallback ناعم: بلا إعداد → SyncState.disabled بلا شبكة ولا أخطاء.
  /// أي فشل شبكة → SyncState.error مع رسالة — لا يرمي استثناءات.
  Future<SyncResult> syncAll() async {
    if (!_settings.isConfigured) {
      _state = SyncState.disabled;
      lastMessage =
          'المزامنة غير مفعّلة بعد — التطبيق يعمل محلياً كاملاً بلا إنترنت. '
          'الصق Project ID و API key في appwrite_config.dart للتفعيل.';
      return SyncResult(state: SyncState.disabled, message: lastMessage);
    }
    _state = SyncState.syncing;
    try {
      // TablesDB هو API الحالي في appwrite 29 (Databases مهجور).
      final db = TablesDB(_clientLive);
      var pushed = 0;
      for (final o in store.orders) {
        await db.upsertRow(
          databaseId: _settings.databaseId,
          tableId: 'orders',
          rowId: o.id,
          data: o.toJson(),
        );
        pushed++;
      }
      for (final c in store.customers) {
        await db.upsertRow(
          databaseId: _settings.databaseId,
          tableId: 'customers',
          rowId: c.id,
          data: c.toJson(),
        );
        pushed++;
      }
      for (final inv in store.invoices) {
        await db.upsertRow(
          databaseId: _settings.databaseId,
          tableId: 'invoices',
          rowId: inv.id,
          data: inv.toJson(),
        );
        pushed++;
      }
      for (final p in store.payments) {
        await db.upsertRow(
          databaseId: _settings.databaseId,
          tableId: 'payments',
          rowId: p.id,
          data: p.toJson(),
        );
        pushed++;
      }

      // سحب الطلبات (أوردرات واتساب المرفوعة من Muse) ودمج الجديد فقط.
      // fromJson متسامح: صفوف ناقصة الحقول (مثل الطلب التجريبي) تُسحب
      // أيضاً بدل تخطيها — البطاقة تعرض «عميل» لغياب الزبون.
      var pulled = 0;
      try {
        final list = await db.listRows(
          databaseId: _settings.databaseId,
          tableId: 'orders',
        );
        for (final row in list.rows) {
          final exists = store.orders.any((o) => o.id == row.$id);
          if (exists) continue;
          try {
            final data = Map<String, dynamic>.from(row.data);
            // صف Appwrite لا يحمل 'id' داخل data (المعرّف في row.$id) —
            // نضعه كي يقرأ OrderItem.fromJson المعرّف ولا يرمي.
            data['id'] ??= row.$id;
            store.orders.add(OrderItem.fromJson(data));
            pulled++;
          } catch (_) {
            // سجل Appwrite تالف كلياً: تخطَّ ولا تكسر المزامنة.
          }
        }
        if (pulled > 0) await store.save();
      } catch (_) {
        // فشل السحب وحده لا يفشل المزامنة كلها (الدفع تم).
      }

      _state = SyncState.synced;
      lastMessage = 'تمت المزامنة: $pushed سجل ↑ / $pulled طلب ↓';
      return SyncResult(
        state: SyncState.synced,
        message: lastMessage,
        pushed: pushed,
        pulled: pulled,
      );
    } catch (e) {
      _state = SyncState.error;
      lastMessage = 'فشل الاتصال بـ Appwrite: $e';
      return SyncResult(state: SyncState.error, message: lastMessage);
    }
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