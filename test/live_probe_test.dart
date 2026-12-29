// Probe حي: يسحب الطلبات من Appwrite بنفس مسار التطبيق (TablesDB).
// test() عادي بلا binding: الـbinding يعترض HTTP إلى 400؛ بلا binding
// يستخدم dart:io HttpClient الحقيقي → شبكة حقيقية. PathProvider مزيف
// لأن ClientIO يقرأ مسار الكوكيز عبر MethodChannel.
import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:granola_app/appwrite_config.dart';
import 'package:granola_app/store.dart';
import 'package:granola_app/sync_manager.dart';
import 'package:hive/hive.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _FakePathProvider extends PathProviderPlatform {
  @override
  Future<String?> getApplicationDocumentsPath() async => '.';
}

void main() {
  PathProviderPlatform.instance = _FakePathProvider();

  // اختبار حي: يعمل محلياً وداخل CI فقط عند حقن المفتاح
  // (--dart-define=APPWRITE_API_KEY أو سر GitHub). بلا مفتاح يُتخطى بنعومة.
  final liveSkip = AppwriteConfig.apiKey.isEmpty
      ? 'اختبار حي — يتطلب حقن APPWRITE_API_KEY وقت البناء'
      : null;

  test(
    'live appwrite: الصف الطلب التجريبي موجود ويُقرأ',
    () async {
      final client =
          Client(endPoint: AppwriteConfig.endpoint)
            ..setProject(AppwriteConfig.projectId);
      client.addHeader('X-Appwrite-Key', AppwriteConfig.apiKey);
      final db = TablesDB(client);
      final row = await db.getRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: 'orders',
        rowId: '6b336d4a0027dffc3448',
      );
      // ignore: avoid_print
      print('TEST ORDER => ${row.data}');
      expect(row.$id, '6b336d4a0027dffc3448');
    },
    skip: liveSkip,
    timeout: const Timeout(Duration(seconds: 40)),
  );

  test(
    'live appwrite: قائمة الطلبات تُسحب كاملة',
    () async {
      final client =
          Client(endPoint: AppwriteConfig.endpoint)
            ..setProject(AppwriteConfig.projectId);
      client.addHeader('X-Appwrite-Key', AppwriteConfig.apiKey);
      final db = TablesDB(client);
      final list = await db.listRows(
        databaseId: AppwriteConfig.databaseId,
        tableId: 'orders',
      );
      // ignore: avoid_print
      print('ORDERS total=${list.total}');
      for (final r in list.rows.take(8)) {
        // ignore: avoid_print
        print('${r.$id} => ${r.data}');
      }
      expect(list.total, greaterThanOrEqualTo(1));
    },
    skip: liveSkip,
    timeout: const Timeout(Duration(seconds: 40)),
  );

  test(
    'end-to-end: SyncManager يسحب الطلب التجريبي إلى المخزن',
    () async {
      // Hive init: save() بعد السحب يكتب الحالة المحفوظة (على الجهاز
      // يهيّئ main() Hive — في الاختبار نهيّئه بمسار مؤقت).
      final dir = await Directory.systemTemp.createTemp('habba_e2e');
      Hive.init(dir.path);
      // مخزن فارغ → syncAll يسحب من Appwrite الحية → الطلب التجريبي يجب
      // أن يظهر (نقطة 5: اختبار حي بعد المزامنة).
      final store = AppStore();
      final mgr = SyncManager(store); // الإعدادات الحية افتراضياً.
      final result = await mgr.syncAll();
      // ignore: avoid_print
      print('SYNC => ${result.state} pushed=${result.pushed} pulled=${result.pulled} msg=${result.message}');
      // صارم: المزامنة يجب أن تنجح فعلاً — قبول حالة error كان يخفي
      // فشل المزامنة ويجعل الاختبار أخضر ظاهرياً.
      expect(result.state, SyncState.synced);
      expect(
        store.orders.any((o) => o.id == '6b336d4a0027dffc3448'),
        isTrue,
        reason: 'الطلب التجريبي يجب أن يُسحب من Appwrite بعد المزامنة',
      );
    },
    skip: liveSkip,
    timeout: const Timeout(Duration(seconds: 60)),
  );
}