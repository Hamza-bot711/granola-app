// اختبارات v5: الوزن النهائي وعائد الدفعة، إجماليات اليوم فقط، إزالة الوصفات
// النائبة، مصدر سعر العبوة الواحد، تنسيق الأسعار، ووزن الوصفة التلقائي.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:granola_app/calculator.dart';
import 'package:granola_app/models.dart';
import 'package:granola_app/store.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  setUpAll(() async {
    // Hive يحتاج مساراً قبل أن يفتح المخزن صندوقه — بلا تهيئة يرمي
    // خطأ منطقة غير ملتقط عند أول حفظ (نمط store_test.dart نفسه).
    final dir = await Directory.systemTemp.createTemp('habba_v5_test');
    Hive.init(dir.path);
  });

  tearDownAll(() async {
    await Hive.deleteFromDisk();
  });

  double dryGramsSum(CalcResult calc) => calc.grams.entries
      .where((e) => e.key != 'oil')
      .fold<double>(0, (sum, e) => sum + e.value);

  test('finalWeight يساوي مجموع المكوّنات الجافة ويتناسب مع الكمية', () {
    final recipes = defaultRecipes();
    final plain = recipes.firstWhere((r) => r.id == 'plain');
    final raisin = recipes.firstWhere((r) => r.id == 'raisin');

    final plain50 = calculateBatch(recipe: plain, oatsGrams: 50);
    final plain100 = calculateBatch(recipe: plain, oatsGrams: 100);
    final raisin50 = calculateBatch(recipe: raisin, oatsGrams: 50);

    expect(plain50.finalWeight, closeTo(200, 0.001));
    expect(plain100.finalWeight, closeTo(400, 0.001));
    expect(raisin50.finalWeight, closeTo(300, 0.001));

    expect(plain50.finalWeight, closeTo(dryGramsSum(plain50), 0.001));
    expect(plain100.finalWeight, closeTo(dryGramsSum(plain100), 0.001));
    expect(raisin50.finalWeight, closeTo(dryGramsSum(raisin50), 0.001));

    for (final recipe in recipes) {
      final calc = calculateBatch(recipe: recipe, oatsGrams: 50);
      expect(calc.finalWeight, closeTo(dryGramsSum(calc), 0.001));
    }
  });

  test('batchYield يحسب عدد العبوات الكاملة عند 400غ ويعيد 0 عند 0غ', () {
    final packages = defaultPackages();
    Package byId(String id) => packages.firstWhere((p) => p.id == id);

    final yield400 = batchYield(400, packages);
    expect(yield400[byId('round')], 2);
    expect(yield400[byId('long')], 4);
    expect(yield400[byId('brown')], 2);
    expect(yield400[byId('transparent')], 2);

    final yieldZero = batchYield(0, packages);
    for (final pkg in packages) {
      expect(yieldZero[pkg], 0);
    }
  });

  test('إجماليات اليوم فقط تفصل طلبات اليوم عن طلبات الأمس', () {
    final store = AppStore();
    final c = store.addCustomer('أم خالد', '771234567', 'صنعاء');
    store.addOrder(
      customerId: c.id,
      recipeId: 'plain',
      packageId: 'round',
      qty: 1,
      sellTotal: 6000,
      paid: 4000,
    );
    store.orders.add(
      OrderItem(
        id: 'o-yesterday',
        customerId: c.id,
        recipeId: 'plain',
        packageId: 'round',
        qty: 1,
        sellTotal: 9000,
        paid: 9000,
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
    );

    expect(store.todaySales, 6000);
    expect(store.todayPaid, 4000);
    expect(store.todayRemaining, 2000);
    expect(store.totalSales, 15000);
  });

  test('لا وصفات نائبة: Recipe.fromJson يتسامح مع isPlaceholder وزعتر موجودة', () {
    final parsed = Recipe.fromJson({
      'id': 'zaatar',
      'name': 'زعتر',
      'flavour': <Map<String, dynamic>>[],
      'finalWeightPer200gBase': 200,
      'isPlaceholder': true,
    });
    expect(parsed.id, 'zaatar');
    expect(parsed.name, 'زعتر');
    expect(parsed.finalWeightPer200gBase, 200);
    expect(parsed.toJson().containsKey('isPlaceholder'), isFalse);

    final recipes = defaultRecipes();
    expect(recipes.any((r) => r.name == 'زعتر'), isTrue);
    expect(recipes.any((r) => r.name.contains('قيد التحديد')), isFalse);
  });

  test('مصدر واحد لأسعار العبوات: updatePackageSellPrice ينعكس على addOrder', () {
    final store = AppStore();
    final c = store.addCustomer('عميل', '', '');

    store.updatePackageSellPrice('round', 8000);
    expect(store.packageById('round').sellPrice, 8000);

    final order = store.addOrder(
      customerId: c.id,
      recipeId: 'plain',
      packageId: 'round',
      qty: 1,
      paid: 0,
    );
    expect(order.sellTotal, 8000);
  });

  test('تنسيق الأسعار بـ fmtInt مع فواصل الآلاف وبلا .0', () {
    expect(fmtInt(6000), '6,000');
    expect(fmtInt(12000), '12,000');

    for (final v in [0.0, 50.0, 999.0, 1500.0, 6000.0, 12000.0, 125000.0]) {
      expect(fmtInt(v), isNot(contains('.0')));
    }
  });

  test('upsertRecipe مع finalWeightPer200gBase: 0 يحسب مجموع الوزن الجاف تلقائياً', () {
    final store = AppStore();
    store.upsertRecipe(
      name: 'اختبار',
      flavour: [FlavourItem('raisin', 40)],
      finalWeightPer200gBase: 0,
    );

    final saved = store.recipes.firstWhere((r) => r.name == 'اختبار');
    expect(saved.finalWeightPer200gBase, 240);
  });
}
