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

  // ملاحظة: لا تعتمد على معرّف طلب محذوف — الطلبات التجريبية قد تُحذف
  // من Appwrite (كما حدث في 2026-12-30)، فيفشل الاختبار الحي رغم أن
  // المزامنة سليمة. الاختبار يقرأ أول طلب موجود فعلاً ثم يتحقق منه.
  test(
    'live appwrite: الصف الطلب التجريبي موجود ويُقرأ',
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
      expect(
        list.total,
        greaterThanOrEqualTo(1),
        reason: 'لا توجد طلبات في Appwrite ليقرأها الاختبار الحي',
      );
      final firstId = list.rows.first.$id;
      final row = await db.getRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: 'orders',
        rowId: firstId,
      );
      // ignore: avoid_print
      print('TEST ORDER => ${row.data}');
      expect(row.$id, firstId);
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
      // اعرف الطلبات الموجودة فعلاً قبل المزامنة (لا تعتمد على معرّف
      // محذوف) — مخزن فارغ → syncAll يسحب من Appwrite الحية → الطلبات
      // الموجودة يجب أن تظهر (نقطة 5: اختبار حي بعد المزامنة).
      final probeClient =
          Client(endPoint: AppwriteConfig.endpoint)
            ..setProject(AppwriteConfig.projectId);
      probeClient.addHeader('X-Appwrite-Key', AppwriteConfig.apiKey);
      final probeDb = TablesDB(probeClient);
      final before = await probeDb.listRows(
        databaseId: AppwriteConfig.databaseId,
        tableId: 'orders',
      );
      expect(
        before.total,
        greaterThanOrEqualTo(1),
        reason: 'لا توجد طلبات في Appwrite ليسحبها الاختبار الحي',
      );
      final expectedIds = before.rows.map((r) => r.$id).toSet();
      final store = AppStore();
      final mgr = SyncManager(store); // الإعدادات الحية افتراضياً.
      final result = await mgr.syncAll();
      // ignore: avoid_print
      print('SYNC => ${result.state} pushed=${result.pushed} pulled=${result.pulled} msg=${result.message}');
      // صارم: المزامنة يجب أن تنجح فعلاً — قبول حالة error كان يخفي
      // فشل المزامنة ويجعل الاختبار أخضر ظاهرياً.
      expect(result.state, SyncState.synced);
      expect(result.pulled, greaterThanOrEqualTo(1));
      expect(
        store.orders.any((o) => expectedIds.contains(o.id)),
        isTrue,
        reason: 'الطلبات الموجودة في Appwrite يجب أن تُسحب إلى المخزن بعد المزامنة',
      );
    },
    skip: liveSkip,
    timeout: const Timeout(Duration(seconds: 60)),
  );
}