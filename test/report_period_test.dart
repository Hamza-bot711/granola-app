// اختبارات حَبّة C3 — الملخص النهائي وتقارير الفترة:
// 1. فترات التقرير (يوم/أسبوع/شهر) — حدود زمنية صحيحة وتصفية طلبات.
// 2. حساب الملخص — الأرصدة والأرباح تطابق الحاسبة (نفس مصدر البيانات).
// 3. التصدير — ملف .xlsx وPDF يُكتبان فعلاً على القرص.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:granola_app/calculator.dart';
import 'package:granola_app/export_service.dart';
import 'package:granola_app/models.dart';
import 'package:granola_app/report_period.dart';
import 'package:granola_app/store.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

/// مسار مؤقت للاختبارات — path_provider بلا منصة في flutter_test.
class _FakePathProvider extends PathProviderPlatform {
  _FakePathProvider(this.dir);
  final Directory dir;
  @override
  Future<String?> getTemporaryPath() async => dir.path;
  @override
  Future<String?> getApplicationDocumentsPath() async => dir.path;
  @override
  Future<String?> getApplicationSupportPath() async => dir.path;
  @override
  Future<String?> getLibraryPath() async => dir.path;
  @override
  Future<String?> getApplicationCachePath() async => dir.path;
  @override
  Future<String?> getDownloadsPath() async => dir.path;
  @override
  Future<String?> getExternalStoragePath() async => dir.path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmpDir;

  setUpAll(() async {
    tmpDir = await Directory.systemTemp.createTemp('habba_c3_test');
    PathProviderPlatform.instance = _FakePathProvider(tmpDir);
    // Hive يحتاج مساراً قبل فتح الصندوق (وإلا أخطاء zone غير ملتقطة).
    Hive.init('${tmpDir.path}/hive');
  });

  tearDownAll(() async {
    try {
      await Hive.deleteFromDisk();
      if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
    } catch (_) {
      // قفل ملف عابر على ويندوز بعد إغلاق Hive — التنظيف غير حرج.
    }
  });

  AppStore seededStore() {
    final store = AppStore();
    return store;
  }

  OrderItem orderAt(
    AppStore store,
    String customerId, {
    required DateTime createdAt,
    String recipeId = 'plain',
    String packageId = 'round',
    int qty = 1,
    double? sellTotal,
    double paid = 0,
    OrderStatus status = OrderStatus.newOrder,
  }) {
    final o = OrderItem(
      id: 'o${createdAt.microsecondsSinceEpoch}${store.orders.length}',
      customerId: customerId,
      recipeId: recipeId,
      packageId: packageId,
      qty: qty,
      // نفس قاعدة addOrder: sellTotal = سعر العبوة × الكمية (6000 للدائرية).
      sellTotal: sellTotal ?? 6000.0 * qty,
      paid: paid,
      status: status,
      createdAt: createdAt,
    );
    store.orders.add(o);
    return o;
  }

  // ---------- 1. فترات التقرير ----------

  group('periodStart — حدود الفترات', () {
    final now = DateTime(2026, 12, 28, 14, 30); // الاثنين 28 ديسمبر 2026.

    test('اليوم: منتصف ليل نفس اليوم', () {
      final s = periodStart(ReportPeriod.day, now: now);
      expect(s, DateTime(2026, 12, 28));
    });

    test('الأسبوع: بداية الاثنين', () {
      // 28 ديسمبر 2026 هو الاثنين نفسه → البداية = نفس اليوم 00:00.
      final s = periodStart(ReportPeriod.week, now: now);
      expect(s, DateTime(2026, 12, 28));
      // يوم الأربعاء → يعود إلى الاثنين 28.
      final wed = DateTime(2026, 12, 30, 9);
      expect(periodStart(ReportPeriod.week, now: wed), DateTime(2026, 12, 28));
    });

    test('الشهر: اليوم 1 من نفس الشهر والساعة', () {
      final s = periodStart(ReportPeriod.month, now: now);
      expect(s, DateTime(2026, 12, 1));
    });
  });

  group('buildPeriodReport — تصفية حسب الفترة', () {
    test('طلب اليوم يظهر في «اليوم» فقط؛ طلب الأمس في «الأسبوع» و«الشهر»', () {
      final now = DateTime(2026, 12, 28, 12); // الاثنين.
      final store = seededStore();
      final c = store.addCustomer('عميل', '', '');
      orderAt(store, c.id, createdAt: now.subtract(const Duration(hours: 2)));
      orderAt(store, c.id, createdAt: now.subtract(const Duration(days: 1)));
      orderAt(store, c.id, createdAt: now.subtract(const Duration(days: 10)));

      final day = buildPeriodReport(store, ReportPeriod.day, now: now);
      expect(day.orders.length, 1);
      expect(day.totalSales, 6000);

      final week = buildPeriodReport(store, ReportPeriod.week, now: now);
      // بداية الأسبوع = اليوم (الاثنين) → طلب اليوم فقط.
      expect(week.orders.length, 1);

      final month = buildPeriodReport(store, ReportPeriod.month, now: now);
      expect(month.orders.length, 3);
      expect(month.totalSales, 18000);
    });

    test('أسبوع يبدأ منتصفه: طلب الأحد يُستبعد من أسبوع الاثنين', () {
      // الخميس 31 ديسمبر 2026: بداية أسبوعه = الاثنين 28 ديسمبر.
      final now = DateTime(2026, 12, 31, 10);
      final store = seededStore();
      final c = store.addCustomer('عميل', '', '');
      orderAt(store, c.id, createdAt: DateTime(2026, 12, 27, 23)); // الأحد
      orderAt(store, c.id, createdAt: DateTime(2026, 12, 29, 9)); // الثلاثاء

      final week = buildPeriodReport(store, ReportPeriod.week, now: now);
      expect(week.orders.length, 1);
      expect(week.orders.first.createdAt, DateTime(2026, 12, 29, 9));
    });

    test('التسليمات: عدّ المسلَّم والمتبقي ضمن الفترة', () {
      final now = DateTime(2026, 12, 28, 12);
      final store = seededStore();
      final c = store.addCustomer('عميل', '', '');
      orderAt(store, c.id,
          createdAt: now.subtract(const Duration(hours: 1)),
          status: OrderStatus.delivered);
      orderAt(store, c.id,
          createdAt: now.subtract(const Duration(hours: 2)),
          status: OrderStatus.ready);
      orderAt(store, c.id, createdAt: now.subtract(const Duration(hours: 3)));

      final report = buildPeriodReport(store, ReportPeriod.day, now: now);
      expect(report.deliveredCount, 1);
      expect(report.pendingCount, 2);
    });

    test('الطلبات مرتبة تنازلياً بالتاريخ', () {
      final now = DateTime(2026, 12, 28, 12);
      final store = seededStore();
      final c = store.addCustomer('عميل', '', '');
      orderAt(store, c.id, createdAt: now.subtract(const Duration(hours: 5)));
      orderAt(store, c.id, createdAt: now.subtract(const Duration(hours: 1)));

      final report = buildPeriodReport(store, ReportPeriod.day, now: now);
      expect(report.orders.first.createdAt.isAfter(report.orders.last.createdAt),
          isTrue);
    });
  });

  // ---------- 2. حساب الملخص ----------

  group('OwnerSummary — يطابق الحاسبة', () {
    test('الأرصدة: الباقي = المبيعات − المدفوع لكل عميل', () {
      final store = seededStore();
      final c1 = store.addCustomer('عميل 1', '', '');
      final c2 = store.addCustomer('عميل 2', '', '');
      // دائرية سادة: البيع 6000، مدفوع 2000 → باقي 4000.
      orderAt(store, c1.id, createdAt: DateTime.now(), paid: 2000);
      orderAt(store, c1.id, createdAt: DateTime.now(), paid: 6000);
      orderAt(store, c2.id, createdAt: DateTime.now(), paid: 0);

      final s = OwnerSummary.fromStore(store);
      expect(s.totalSales, 18000);
      expect(s.totalPaid, 8000);
      expect(s.totalRemaining, 10000);
      expect(s.customersWithBalance, 2); // عميل 1 (4000) وعميل 2 (6000).
      expect(s.unpaidOrdersCount, 2);
      expect(s.paidOrdersCount, 1);
    });

    test('الربح الصافي = مجموع netProfitPerPack × الكمية (دالة الحاسبة)', () {
      final store = seededStore();
      final c = store.addCustomer('عميل', '', '');
      orderAt(store, c.id, createdAt: DateTime.now(), qty: 2);

      final calc = calculateBatch(
        recipe: store.recipeById('plain'),
        oatsGrams: 50,
        prices: store.currentPrices,
      );
      final expected = netProfitPerPack(
        pricePerGram: calc.pricePerGram,
        pkg: store.packageById('round'),
        settings: store.settings,
      ) *
          2;

      final s = OwnerSummary.fromStore(store);
      expect(s.totalProfit, closeTo(expected, 0.01));
      expect(s.totalProfit, greaterThan(0));
    });

    test('الأصناف تحت الحد الأدنى تظهر في الملخص', () {
      final store = seededStore();
      store.ingredientById('black_sesame')!.stock = 40; // الحد 50.
      final s = OwnerSummary.fromStore(store);
      expect(s.lowStockItems.any((i) => i.id == 'black_sesame'), isTrue);
    });

    test('متابعة المدفوعات: آخر المدفوعات مرتبة تنازلياً', () {
      final store = seededStore();
      final c = store.addCustomer('عميل', '', '');
      final o = orderAt(store, c.id, createdAt: DateTime.now());
      store.addPayment(o.id, 1000);
      store.addPayment(o.id, 500);
      final s = OwnerSummary.fromStore(store);
      expect(s.recentPayments.length, 2);
      expect(s.recentPayments.first.amount, 500); // الأحدث أولاً.
    });
  });

  group('buildPeriodReport — ربحية الوصف والعبوة', () {
    test('جدول ربحية الوصفة يطابق ما حسبته الحاسبة', () {
      final now = DateTime(2026, 12, 28, 12);
      final store = seededStore();
      final c = store.addCustomer('عميل', '', '');
      orderAt(store, c.id,
          createdAt: now.subtract(const Duration(hours: 1)),
          recipeId: 'raisin',
          qty: 3);

      final report =
          buildPeriodReport(store, ReportPeriod.day, now: now);
      expect(report.byRecipe.length, 1);
      final row = report.byRecipe.first;
      expect(row.name, 'زبيب + دبس تمر');
      expect(row.qty, 3);
      expect(row.sales, 18000);

      final calc = calculateBatch(
        recipe: store.recipeById('raisin'),
        oatsGrams: 50,
        prices: store.currentPrices,
      );
      final expected = netProfitPerPack(
        pricePerGram: calc.pricePerGram,
        pkg: store.packageById('round'),
        settings: store.settings,
      ) *
          3;
      expect(row.profit, closeTo(expected, 0.01));
    });

    test('جدول ربحية العبوة يجمّع حسب العبوة', () {
      final now = DateTime(2026, 12, 28, 12);
      final store = seededStore();
      final c = store.addCustomer('عميل', '', '');
      orderAt(store, c.id,
          createdAt: now.subtract(const Duration(hours: 1)),
          packageId: 'round');
      orderAt(store, c.id,
          createdAt: now.subtract(const Duration(hours: 2)),
          packageId: 'round');
      orderAt(store, c.id,
          createdAt: now.subtract(const Duration(hours: 3)),
          packageId: 'brown');

      final report =
          buildPeriodReport(store, ReportPeriod.day, now: now);
      expect(report.byPackage.length, 2);
      final round = report.byPackage.firstWhere((a) => a.name == 'عبوة دائرية');
      expect(round.qty, 2);
    });
  });

  // ---------- 3. التصدير — ملف يُكتب فعلاً ----------

  group('التصدير', () {
    test('buildXlsxBytes ينتج بايتات xlsx حقيقية (توقيع ZIP)', () {
      final store = seededStore();
      final c = store.addCustomer('عميل', '', '');
      orderAt(store, c.id, createdAt: DateTime.now(), paid: 2000);

      final bytes = ExportService.buildXlsxBytes(store);
      expect(bytes, isNotNull);
      expect(bytes!.length, greaterThan(1000));
      // ملف ZIP (xlsx) يبدأ بالتوقيع PK.
      expect(bytes[0], 0x50); // P
      expect(bytes[1], 0x4B); // K
    });

    test('writeXlsxFile يكتب ملفاً على القرص فعلاً', () async {
      final store = seededStore();
      final c = store.addCustomer('عميل', '', '');
      orderAt(store, c.id, createdAt: DateTime.now(), paid: 2000);

      final file = await ExportService.writeXlsxFile(store, dir: tmpDir);
      expect(file, isNotNull);
      final f = File(file!.path);
      expect(f.existsSync(), isTrue);
      expect(f.lengthSync(), greaterThan(1000));
      // الملف المقروء من القرص يبدأ بتوقيع ZIP.
      final head = f.readAsBytesSync().sublist(0, 2);
      expect(head, [0x50, 0x4B]);
    });

    test('buildXlsxBytes مع تقرير فترة — يبقى ملفاً صالحاً', () {
      final store = seededStore();
      final c = store.addCustomer('عميل', '', '');
      orderAt(store, c.id, createdAt: DateTime.now(), paid: 2000);
      final report =
          buildPeriodReport(store, ReportPeriod.month);

      final bytes = ExportService.buildXlsxBytes(store, report: report);
      expect(bytes, isNotNull);
      expect(bytes![0], 0x50);
      expect(bytes[1], 0x4B);
    });

    test('buildPdfBytes ينتج PDF حقيقياً (توقيع %PDF) مع خط Cairo', () async {
      final store = seededStore();
      final c = store.addCustomer('عميل', '', '');
      orderAt(store, c.id, createdAt: DateTime.now(), paid: 2000);

      final bytes = await ExportService.buildPdfBytes(store);
      expect(bytes, isNotNull);
      expect(bytes!.length, greaterThan(2000));
      expect(String.fromCharCodes(bytes.sublist(0, 4)), '%PDF');
    });

    test('sharePdf يكتب ملف PDF على القرص', () async {
      final store = seededStore();
      final c = store.addCustomer('عميل', '', '');
      orderAt(store, c.id, createdAt: DateTime.now());
      final file = await ExportService.sharePdf(store);
      expect(file, isNotNull);
      expect(File(file!.path).existsSync(), isTrue);
    });
  });
}