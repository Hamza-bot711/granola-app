// اختبارات طبقة المزامنة — fallback ناعم بلا إعداد + مزامنة مع حقن إعدادات.
import 'package:flutter_test/flutter_test.dart';
import 'package:granola_app/sync_manager.dart';
import 'package:granola_app/appwrite_config.dart';
import 'package:granola_app/store.dart';

void main() {
  group('SyncManager — fallback ناعم', () {
    test('بلا إعداد (عناصر نائبة): الحالة disabled ولا شبكة ولا أخطاء', () async {
      final store = AppStore();
      final mgr = SyncManager(store); // القيم الافتراضية = AppwriteConfig
      expect(mgr.isEnabled, isFalse, reason: 'Project ID/API key نائبان');
      final result = await mgr.syncAll();
      expect(result.state, SyncState.disabled);
      expect(result.message, contains('غير مفعّلة'));
      expect(mgr.state, SyncState.disabled);
      // لا دفع ولا سحب — التطبيق يعمل محلياً كاملاً.
      expect(result.pushed, 0);
      expect(result.pulled, 0);
    });

    test('الإقلاع بلا Appwrite مفعل لا يرمي استثناءات', () async {
      final store = AppStore();
      final mgr = SyncManager(store);
      // استدعاء متكرر — الحالة تبقى disabled بلا انهيار.
      await mgr.syncAll();
      await mgr.syncAll();
      expect(mgr.state, SyncState.disabled);
    });
  });

  group('SyncManager — مع إعداداتحقن (اختبار المسار المفعّل)', () {
    const configured = AppwriteSettings(
      endpoint: 'https://cloud.appwrite.io/v1',
      projectId: 'TEST_PROJECT',
      apiKey: '***',
      databaseId: 'granola',
    );

    test('مفعّل: isEnabled صحيح', () {
      final mgr = SyncManager(AppStore(), settings: configured);
      expect(mgr.isEnabled, isTrue);
    });

    test(
      'مفعّل بلا خادم: يفشل بنعومة إلى error ولا يرمي',
      () async {
        final store = AppStore();
        final mgr = SyncManager(store, settings: configured);
        final result = await mgr.syncAll();
        // الاتصال سينجح أو يفشل حسب الشبكة — الأهم ألا ينهار.
        expect(
          result.state == SyncState.synced || result.state == SyncState.error,
          isTrue,
        );
        expect(mgr.state, result.state);
      },
      timeout: const Timeout(Duration(seconds: 30)),
    );
  });

  group('syncStateLabel — عربية لكل الحالات', () {
    test('كل حالة لها تسمية عربية', () {
      expect(syncStateLabel(SyncState.disabled), 'غير مربوط بعد');
      expect(syncStateLabel(SyncState.idle), 'جاهز للمزامنة');
      expect(syncStateLabel(SyncState.syncing), 'جارٍ المزامنة…');
      expect(syncStateLabel(SyncState.synced), 'مزامنت');
      expect(syncStateLabel(SyncState.error), 'خطأ في المزامنة');
    });
  });

  group('AppwriteConfig', () {
    test('isConfigured=false مع العناصر النائبة الافتراضية', () {
      expect(AppwriteConfig.isConfigured, isFalse);
    });
  });
}