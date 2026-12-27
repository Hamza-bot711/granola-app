// اختبارات النواة الجديدة (الحَبّة C1):
// round-trip الحفظ المحلي، خصم المخزون عند الطلب، حساب الدفعة/الباقي،
// وتحديث سعر الجرام من الفاتورة.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:granola_app/calculator.dart';
import 'package:granola_app/models.dart';
import 'package:granola_app/store.dart';

void main() {
  late Directory tmpDir;

  setUpAll(() async {
    tmpDir = await Directory.systemTemp.createTemp('habba_store_test');
    Hive.init(tmpDir.path);
  });

  tearDownAll(() async {
    await Hive.deleteFromDisk();
  });

  // عزل الاختبارات: كل اختبار يبدأ بصندوق فارغ (إلا round-trip الذي
  // يحفظ ويقرأ داخل الاختبار نفسه).
  tearDown(() async {
    final box = await Hive.openBox(LocalStore.boxName);
    await box.clear();
  });

  AppStore newStore() => AppStore();

  test('round-trip الحفظ: البيانات تنجو من إعادة التشغيل', () async {
    final store = newStore();
    final c = store.addCustomer('حمزة', '777000111', 'صنعاء');
    final o = store.addOrder(
      customerId: c.id,
      recipeId: 'raisin',
      packageId: 'round',
      qty: 2,
      paid: 3000,
      deliveryCost: 833,
    );
    store.addPayment(o.id, 1000, 'تحويل');
    store.addInvoice('oats', 'مورد الزرع', 800, 9600);
    store.upsertRecipe(
      name: 'وصفة خاصة',
      flavour: [FlavourItem('choc_raw', 50)],
      finalWeightPer200gBase: 250,
    );
    store.upsertPackage(
      name: 'عبوة هدية',
      capacityGrams: 200,
      packageWeightGrams: 10,
      packagePrice: 90,
      sellPrice: 9000,
    );
    store.settings.stickerCost = 8.5;
    store.settings.labourAvg = 120;
    await store.save();

    // إعادة تشغيل: مخزن جديد يحمّل من القرص.
    final store2 = newStore();
    await store2.load();

    expect(store2.customers.length, 1);
    expect(store2.customers.first.name, 'حمزة');
    expect(store2.customers.first.phone, '777000111');

    expect(store2.orders.length, 1);
    final o2 = store2.orders.first;
    expect(o2.id, o.id);
    expect(o2.recipeId, 'raisin');
    expect(o2.qty, 2);
    expect(o2.sellTotal, 12000);
    expect(o2.paid, 4000); // 3000 + 1000
    expect(o2.remaining, 8000);
    expect(o2.deliveryCost, 833);

    expect(store2.payments.length, 2);
    expect(store2.payments.last.amount, 1000);
    expect(store2.payments.last.method, 'تحويل');

    expect(store2.invoices.length, 1);
    expect(store2.invoices.first.supplier, 'مورد الزرع');
    final oats = store2.ingredientById('oats')!;
    expect(oats.pricePerGram, closeTo(12.0, 0.001));
    // خصم الطلب: raisin/دائرية 140غ×2 → العامل = 280/300 → شوفان 46.67غ.
    expect(oats.stock, closeTo(1500 - 50 * 280 / 300 + 800, 0.01));

    expect(store2.recipes.where((r) => r.name == 'وصفة خاصة').length, 1);
    expect(store2.packages.where((p) => p.name == 'عبوة هدية').length, 1);

    expect(store2.settings.stickerCost, 8.5);
    expect(store2.settings.labourAvg, 120);
  });

  test('أول تشغيل بلا حفظ: البيانات الافتراضية تُزرع', () async {
    final store = newStore();
    await store.load(); // لا شيء محفوظ — تبقى الافتراضيات.
    expect(store.ingredients.length, greaterThanOrEqualTo(17));
    expect(store.recipes.length, greaterThanOrEqualTo(5));
    expect(store.packages.length, 4);
  });

  test('خصم المخزون: تسجيل طلب ينقص المكونات والزيت', () {
    final store = newStore();
    final c = store.addCustomer('عميل', '', '');
    // عبوة دائرية 140غ سادة: العامل = 140/200 = 0.7
    store.addOrder(
      customerId: c.id,
      recipeId: 'plain',
      packageId: 'round',
      qty: 1,
      paid: 0,
    );
    final oats = store.ingredientById('oats')!;
    final oil = store.ingredientById('oil')!;
    expect(oats.stock, closeTo(1500 - 35, 0.01)); // 1500 - 50×0.7
    expect(oil.stock, closeTo(500 - 21, 0.01)); // 500 - 30×0.7
    // كمية 2 → خصم مضاعف.
    store.addOrder(
      customerId: c.id,
      recipeId: 'plain',
      packageId: 'round',
      qty: 2,
      paid: 0,
    );
    expect(oats.stock, closeTo(1500 - 35 - 70, 0.01));
    // المخزون لا يقل عن صفر.
    final walnut = store.ingredientById('walnut')!;
    walnut.stock = 5;
    store.addOrder(
      customerId: c.id,
      recipeId: 'plain',
      packageId: 'brown',
      qty: 5,
      paid: 0,
    );
    expect(walnut.stock, 0);
  });

  test('orderUsage: العامل من سعة العبوة والوزن النهائي للوصفة', () {
    final recipe = defaultRecipes().firstWhere((r) => r.id == 'raisin');
    final pkg = defaultPackages().firstWhere((p) => p.id == 'round');
    final usage = orderUsage(recipe: recipe, pkg: pkg, qty: 1); // 140/300 عامل
    final factor = 140 / 300;
    expect(usage['oats'], closeTo(50 * factor, 0.01));
    expect(usage['oil'], closeTo(30 * factor, 0.01));
    expect(usage['raisin'], closeTo(40 * factor, 0.01));
    expect(usage['date_molasses'], closeTo(60 * factor, 0.01));
  });

  test('حساب الدفعة/الباقي: تسجيل دفعة يحدّث الرصيد والتقرير', () {
    final store = newStore();
    final c = store.addCustomer('عميل', '', '');
    final o = store.addOrder(
      customerId: c.id,
      recipeId: 'plain',
      packageId: 'round',
      qty: 1,
      paid: 2000,
    );
    expect(o.sellTotal, 6000);
    expect(o.paid, 2000);
    expect(o.remaining, 4000);
    expect(store.totalPaid, 2000);
    expect(store.totalRemaining, 4000);

    store.addPayment(o.id, 1500, 'تحويل');
    expect(o.paid, 3500);
    expect(o.remaining, 2500);
    expect(store.payments.length, 2);
    expect(store.totalPaid, 3500);

    // تسعير خاص يتجاوز سعر العبوة × الكمية.
    final o2 = store.addOrder(
      customerId: c.id,
      recipeId: 'plain',
      packageId: 'round',
      qty: 1,
      sellTotal: 5500,
      paid: 5500,
    );
    expect(o2.sellTotal, 5500);
    expect(o2.remaining, 0);
  });

  test('فاتورة جديدة: سعر الجرام والمخزون يتحدّثان في كل التطبيق', () {
    final store = newStore();
    store.addInvoice('almond', 'مورد اللوز', 200, 5000); // 25/جرام
    final almond = store.ingredientById('almond')!;
    expect(almond.pricePerGram, closeTo(25.0, 0.001));
    expect(almond.stock, closeTo(701, 0.001)); // 501 + 200
    // الحاسبة تستخدم السعر الجديد.
    final plain = defaultRecipes().firstWhere((r) => r.id == 'plain');
    final calc = calculateBatch(
      recipe: plain,
      oatsGrams: 50,
      prices: store.currentPrices,
    );
    expect(calc.pricePerGram, greaterThan(14.77));
  });

  test('تنبيه الحد الأدنى: lowStock يكشف المكونات تحت الحد', () {
    final store = newStore();
    store.ingredientById('black_sesame')!.stock = 40; // الحد 50
    final low = store.lowStock;
    expect(low.any((i) => i.id == 'black_sesame'), isTrue);
    expect(low.every((i) => i.stock <= i.minStock), isTrue);
  });

  test('حالة الطلب: جديد → جاهز → تم التوصيل + متأخر', () {
    final store = newStore();
    final c = store.addCustomer('عميل', '', '');
    final o = store.addOrder(
      customerId: c.id,
      recipeId: 'plain',
      packageId: 'round',
      qty: 1,
      paid: 0,
    );
    expect(o.status, OrderStatus.newOrder);
    store.setOrderStatus(o, OrderStatus.ready);
    expect(o.status, OrderStatus.ready);
    store.setOrderStatus(o, OrderStatus.delivered);
    expect(o.status, OrderStatus.delivered);
    expect(orderIsLate(o), isFalse); // موصَّل ليس متأخراً
    // طلب جديد أُنشئ الآن ليس متأخراً بعد.
    expect(orderIsLate(store.orders.first), isFalse);
  });
}
