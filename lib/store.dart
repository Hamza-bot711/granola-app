// مخزن البيانات — حفظ محلي عبر Hive (ينجو من إعادة التشغيل) + نواة المرحلة 2.
// يعمل بدون إنترنت. المزامنة مع Appwrite تتم لاحقاً عند إدخال بيانات
// الاعتماد الحقيقية في appwrite_config.dart (انظر AppwriteConfig.isConfigured).
// التصدير: CSV متوافق مع Excel + تقرير نصي جاهز للطباعة/PDF.
//
// الحفظ: كل تعديل على المخزن يستدعي _persist() التي تكتب الحالة كاملة
// (JSON واحد) في Hive box باسم 'habba_store'. عند الإقلاع load() تقرأ
// الحالة المحفوظة؛ إن لم توجد (أول تشغيل) تُزرع البيانات الافتراضية.

import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import 'calculator.dart';
import 'models.dart';

/// اسم صندوق Hive والحفظ المحلي — قابل للتبديل في الاختبارات (Hive.init).
class LocalStore {
  static const boxName = 'habba_store_v1';
  static const stateKey = 'state';

  /// قراءة الحالة المحفوظة (null = لا شيء محفوظ بعد).
  static Future<String?> read() async {
    try {
      final box = await Hive.openBox(boxName);
      return box.get(stateKey) as String?;
    } catch (_) {
      // Hive غير مُهيّأ (اختبارات/ويب): الحالة تبقى في الذاكرة فقط.
      return null;
    }
  }

  /// كتابة الحالة المحفوظة.
  static Future<void> write(String json) async {
    try {
      final box = await Hive.openBox(boxName);
      await box.put(stateKey, json);
    } catch (_) {
      // تخزين غير متاح: الحفظ في الذاكرة فقط.
    }
  }
}

class AppStore {
  final Settings settings = Settings();
  final List<Ingredient> ingredients = [];
  final List<Recipe> recipes = [];
  final List<Package> packages = [];
  final List<Customer> customers = [];
  final List<OrderItem> orders = [];
  final List<Payment> payments = [];
  final List<Invoice> invoices = [];

  AppStore() {
    _seedIngredients();
    recipes.addAll(defaultRecipes());
    packages.addAll(defaultPackages());
  }

  /// تحميل الحالة المحفوظة عند الإقلاع. إن وُجد محفوظ تُستبدل
  // القيم الافتراضية بالكامل؛ وإن غاب أو فُسد تُبقى الافتراضيات.
  Future<void> load() async {
    final raw = await LocalStore.read();
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      _applyJson(j);
    } catch (_) {
      // حالة محفوظة تالفة: لا نكسر التطبيق — نُبقي الافتراضيات.
    }
  }

  /// حفظ الحالة كاملة (يستدعى بعد كل تعديل).
  Future<void> save() async {
    await LocalStore.write(jsonEncode(toJson()));
  }

  void _persist() {
    // حفظ في الخلفية — الواجهة لا تنتظر القرص.
    save();
  }

  Map<String, dynamic> toJson() => {
    'settings': settings.toJson(),
    'ingredients': ingredients.map((i) => i.toJson()).toList(),
    'recipes': recipes.map((r) => r.toJson()).toList(),
    'packages': packages.map((p) => p.toJson()).toList(),
    'customers': customers.map((c) => c.toJson()).toList(),
    'orders': orders.map((o) => o.toJson()).toList(),
    'payments': payments.map((p) => p.toJson()).toList(),
    'invoices': invoices.map((i) => i.toJson()).toList(),
  };

  void _applyJson(Map<String, dynamic> j) {
    if (j['settings'] is Map) {
      final s = Settings.fromJson(j['settings'] as Map<String, dynamic>);
      settings
        ..stickerCost = s.stickerCost
        ..packagingExtra = s.packagingExtra
        ..deliveryPerOrder = s.deliveryPerOrder
        ..electricityPerPack = s.electricityPerPack
        ..labourAvg = s.labourAvg;
    }
    void replace<T>(
      List<T> target,
      Object? src,
      T Function(Map<String, dynamic>) from,
    ) {
      target
        ..clear()
        ..addAll(
          (src as List? ?? []).map((e) => from(e as Map<String, dynamic>)),
        );
    }

    replace(ingredients, j['ingredients'], Ingredient.fromJson);
    replace(recipes, j['recipes'], Recipe.fromJson);
    replace(packages, j['packages'], Package.fromJson);
    replace(customers, j['customers'], Customer.fromJson);
    replace(orders, j['orders'], OrderItem.fromJson);
    replace(payments, j['payments'], Payment.fromJson);
    replace(invoices, j['invoices'], Invoice.fromJson);

    // حالة محفوظة ناقصة: زرع الافتراضيات المفقودة دون كسر البيانات.
    if (ingredients.isEmpty) _seedIngredients();
    if (recipes.isEmpty) recipes.addAll(defaultRecipes());
    if (packages.isEmpty) packages.addAll(defaultPackages());
  }

  void _seedIngredients() {
    const seed = [
      ('oats', 'شوفان', 'غ', 9.00, 1500.0, 200.0),
      ('pumpkin', 'بذور اليقطين', 'غ', 11.31, 687.0, 100.0),
      ('sunflower', 'بذور دوار الشمس', 'غ', 7.07, 502.0, 100.0),
      ('almond', 'لوز', 'غ', 19.80, 501.0, 100.0),
      ('white_sesame', 'سمسم أبيض', 'غ', 7.11, 266.0, 50.0),
      ('walnut', 'عين الجمل', 'غ', 14.49, 281.0, 50.0),
      ('black_sesame', 'سمسم أسود', 'غ', 5.75, 250.0, 50.0),
      ('raisin', 'زبيب', 'غ', 24.72, 504.0, 100.0),
      ('date_molasses', 'دبس التمر', 'غ', 8.00, 500.0, 100.0),
      ('choc_mega', 'قالب شوكولاتة ميجا', 'غ', 15.15, 371.0, 50.0),
      ('choc_belgian', 'شوكولاتة بلجيكي', 'غ', 19.67, 243.0, 50.0),
      ('choc_raw', 'شوكولاتة خام', 'غ', 10.53, 467.0, 50.0),
      ('cherry', 'كرز مجفف', 'غ', 23.91, 202.0, 50.0),
      ('peach', 'خوخ مجفف', 'غ', 17.72, 250.0, 50.0),
      ('apple_dried', 'تفاح مجفف', 'غ', 15.74, 252.0, 50.0),
      ('mango_dried', 'منجا مجفف', 'غ', 16.81, 252.0, 50.0),
      ('fruit_flakes', 'رقائق الفواكه', 'غ', 31.14, 253.0, 50.0),
      ('oil', 'زيت جوز هند عضوي', 'مل', 24.33, 500.0, 100.0),
    ];
    for (final s in seed) {
      ingredients.add(
        Ingredient(
          id: s.$1,
          name: s.$2,
          unit: s.$3,
          pricePerGram: s.$4,
          stock: s.$5,
          minStock: s.$6,
        ),
      );
    }
  }

  /// أسعار الجرام الحالية (من الفواتير) — تُستخدم في الحاسبة،
  /// فإذا تغيّر سعر صنف، تتغير كل الحسابات والعروض تلقائياً.
  Map<String, double> get currentPrices => {
    for (final i in ingredients) i.id: i.pricePerGram,
  };

  /// مكونات تحت أو عند حد التنبيه.
  List<Ingredient> get lowStock =>
      ingredients.where((i) => i.stock <= i.minStock).toList();

  Recipe recipeById(String id) =>
      recipes.firstWhere((r) => r.id == id, orElse: () => recipes.first);
  Recipe? recipeByIdOrNull(String id) {
    if (id.isEmpty) return null;
    for (final r in recipes) {
      if (r.id == id) return r;
    }
    return null;
  }

  Package packageById(String id) =>
      packages.firstWhere((p) => p.id == id, orElse: () => packages.first);
  Package? packageByIdOrNull(String id) {
    if (id.isEmpty) return null;
    for (final p in packages) {
      if (p.id == id) return p;
    }
    return null;
  }

  Ingredient? ingredientById(String id) {
    for (final i in ingredients) {
      if (i.id == id) return i;
    }
    return null;
  }

  Customer? customerById(String id) {
    if (id.isEmpty) return null;
    for (final c in customers) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// دمج عملاء مسحوبين من Appwrite حسب معرّف الصف (row.$id) — يتخطى
  /// المكرر. يُستخدم في المزامنة (sync_manager.dart).
  /// يرجع عدد العملاء الجدد المضافين.
  int mergeCustomers(List<Customer> incoming) {
    var added = 0;
    for (final c in incoming) {
      if (customers.any((x) => x.id == c.id)) continue;
      customers.add(c);
      added++;
    }
    if (added > 0) _persist();
    return added;
  }

  /// كل الطلبات التابعة لعميل معيّن.
  List<OrderItem> ordersForCustomer(String customerId) {
    if (customerId.isEmpty) return const [];
    return orders.where((o) => o.customerId == customerId).toList();
  }

  /// إجمالي المبيعات لعميل معيّن.
  double totalSalesFor(String customerId) =>
      ordersForCustomer(customerId).fold(0.0, (s, o) => s + o.sellTotal);

  /// إجمالي المدفوع لعميل معيّن.
  double totalPaidFor(String customerId) =>
      ordersForCustomer(customerId).fold(0.0, (s, o) => s + o.paid);

  /// إجمالي المتبقي على عميل معيّن.
  double totalRemainingFor(String customerId) =>
      ordersForCustomer(customerId).fold(0.0, (s, o) => s + o.remaining);

  int _idSeq = 0;

  /// معرّف فريد: الطابع الزمني + عدّاد تصاعدي. بلا العدّاد يتصادق المعرّفان
  /// عند إنشاء سجلين في نفس المللي ثانية (عميلان متتاليان → نفس المعرّف →
  /// اختبارات الأرصدة تفشل وتكرار سجلات في الطلبات الحقيقية).
  String _newId(String prefix) =>
      '$prefix${DateTime.now().microsecondsSinceEpoch}${_idSeq++}';

  /// معرّف فريد لعميل جديد (تستخدمه المزامنة عند إنشاء عميل تلقائياً).
  String nextCustomerId() => _newId('c');

  Customer addCustomer(String name, String phone, String location) {
    final c = Customer(
      id: _newId('c'),
      name: name,
      phone: phone,
      location: location,
    );
    customers.add(c);
    _persist();
    return c;
  }

  /// تسجيل طلب كامل: يُخصم المخزون تلقائياً (orderUsage)، وتُسجَّل
  /// الدفعة الأولى كسجل Payment مستقل إن كانت paid > 0.
  /// [sellTotal] الاختياري يتجاوز سعر العبوة × الكمية (تسعير خاص).
  OrderItem addOrder({
    required String customerId,
    required String recipeId,
    required String packageId,
    required int qty,
    required double paid,
    double deliveryCost = 0,
    double? sellTotal,
    String source = 'manual',
  }) {
    final pkg = packageById(packageId);
    final o = OrderItem(
      id: _newId('o'),
      customerId: customerId,
      recipeId: recipeId,
      packageId: packageId,
      qty: qty,
      sellTotal: sellTotal ?? pkg.sellPrice * qty,
      paid: 0,
      deliveryCost: deliveryCost,
      createdAt: DateTime.now(),
      source: source,
    );
    orders.add(o);
    _deductStock(recipeById(recipeId), pkg, qty);
    if (paid > 0) {
      addPayment(o.id, paid);
    } else {
      _persist();
    }
    return o;
  }

  /// خصم مكونات الطلب من المخزون (لا يقل عن صفر).
  void _deductStock(Recipe recipe, Package pkg, int qty) {
    final usage = orderUsage(recipe: recipe, pkg: pkg, qty: qty);
    for (final e in usage.entries) {
      final ing = ingredientById(e.key);
      if (ing == null) continue;
      ing.stock = (ing.stock - e.value).clamp(0, double.infinity);
    }
  }

  void addPayment(String orderId, double amount, [String method = 'نقدي']) {
    payments.add(
      Payment(
        id: _newId('p'),
        orderId: orderId,
        amount: amount,
        date: DateTime.now(),
        method: method,
      ),
    );
    for (final o in orders) {
      if (o.id == orderId) o.paid += amount;
    }
    _persist();
  }

  void setOrderStatus(OrderItem order, OrderStatus status) {
    order.status = status;
    _persist();
  }

  /// تعديل طلب قائم (كمية/وصفة/عبوة/عميل/أسعار/حالة/ملاحظات) — يشمل
  /// طلبات الواتساب المسحوبة من Appwrite. المخزون يُعدَّل بالفرق:
  /// استهلاك التعديل − استهلاك الأصل، فلا يُخصم مرتين.
  void updateOrder(
    OrderItem order, {
    required String customerId,
    required String recipeId,
    required String packageId,
    required int qty,
    required double sellTotal,
    double? paid,
    double? deliveryCost,
    OrderStatus? status,
    String? notes,
  }) {
    final oldRecipe = recipeById(order.recipeId);
    final oldPkg = packageById(order.packageId);
    final oldUsage = orderUsage(
      recipe: oldRecipe,
      pkg: oldPkg,
      qty: order.qty,
    );
    final newUsage = orderUsage(
      recipe: recipeById(recipeId),
      pkg: packageById(packageId),
      qty: qty,
    );
    // تسوية المخزون: إرجاع القديم ثم خصم الجديد (يدعم الاختلاف عن الصفر).
    for (final e in oldUsage.entries) {
      final ing = ingredientById(e.key);
      if (ing == null) continue;
      ing.stock += e.value;
    }
    for (final e in newUsage.entries) {
      final ing = ingredientById(e.key);
      if (ing == null) continue;
      ing.stock = (ing.stock - e.value).clamp(0, double.infinity);
    }

    order
      ..customerId = customerId
      ..recipeId = recipeId
      ..packageId = packageId
      ..qty = qty
      ..sellTotal = sellTotal
      ..deliveryCost = deliveryCost ?? order.deliveryCost
      ..notes = notes ?? order.notes;
    if (status != null) order.status = status;
    if (paid != null && paid != order.paid) order.paid = paid;
    _persist();
  }

  /// إضافة/تعديل وصفة (المحرر الكامل في forms.dart).
  void upsertRecipe({
    String? id,
    required String name,
    required List<FlavourItem> flavour,
    required double finalWeightPer200gBase,
  }) {
    final rid = id ?? 'custom${DateTime.now().millisecondsSinceEpoch}';
    final idx = recipes.indexWhere((r) => r.id == rid);
    final draft = Recipe(
      id: rid,
      name: name,
      flavour: flavour,
      finalWeightPer200gBase: finalWeightPer200gBase,
    );
    final r = finalWeightPer200gBase <= 0
        ? Recipe(
            id: rid,
            name: name,
            flavour: flavour,
            finalWeightPer200gBase: recipeDryWeight(draft),
          )
        : draft;
    if (idx >= 0) {
      recipes[idx] = r;
    } else {
      recipes.add(r);
    }
    _persist();
  }

  void removeRecipe(String id) {
    recipes.removeWhere((r) => r.id == id);
    _persist();
  }

  /// إضافة/تعديل عبوة (المحرر الكامل في forms.dart).
  void upsertPackage({
    String? id,
    required String name,
    required double capacityGrams,
    required double packageWeightGrams,
    required double packagePrice,
    required double sellPrice,
  }) {
    final pid = id ?? 'pkg${DateTime.now().millisecondsSinceEpoch}';
    final idx = packages.indexWhere((p) => p.id == pid);
    final p = Package(
      id: pid,
      name: name,
      capacityGrams: capacityGrams,
      packageWeightGrams: packageWeightGrams,
      packagePrice: packagePrice,
      sellPrice: sellPrice,
    );
    if (idx >= 0) {
      packages[idx] = p;
    } else {
      packages.add(p);
    }
    _persist();
  }

  void removePackage(String id) {
    packages.removeWhere((p) => p.id == id);
    _persist();
  }

  /// تحديث سعر بيع عبوة واحدة (مصدر واحد لسعر البيع) مع الحفظ.
  void updatePackageSellPrice(String packageId, double sellPrice) {
    final pkg = packageByIdOrNull(packageId);
    if (pkg == null) return;
    pkg.sellPrice = sellPrice;
    _persist();
  }

  /// تحديث سعر الجرام/المل لمكوّن واحد مع الحفظ.
  void updateIngredientPrice(String ingredientId, double pricePerGram) {
    final ing = ingredientById(ingredientId);
    if (ing == null) return;
    ing.pricePerGram = pricePerGram;
    _persist();
  }

  /// فاتورة جديدة: تحدّث سعر الجرام وتضيف الكمية للمخزون تلقائياً.
  void addInvoice(
    String ingredientId,
    String supplier,
    double qty,
    double totalPrice, {
    DateTime? date,
  }) {
    invoices.add(
      Invoice(
        id: _newId('i'),
        ingredientId: ingredientId,
        supplier: supplier,
        qty: qty,
        totalPrice: totalPrice,
        date: date ?? DateTime.now(),
      ),
    );
    // تحديث سعر الجرام من الفاتورة الجديدة — تتغير كل الحسابات تلقائياً
    for (final ing in ingredients) {
      if (ing.id == ingredientId && qty > 0) {
        ing.pricePerGram = totalPrice / qty;
        ing.stock += qty;
      }
    }
    _persist();
  }

  // ---- التقارير ----
  /// يتحقق إن كان التاريخ في اليوم الحالي (بالتوقيت المحلي).
  static bool isToday(DateTime d) {
    final local = d.toLocal();
    final now = DateTime.now();
    return local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
  }

  double get todaySales => orders
      .where((o) => isToday(o.createdAt))
      .fold(0.0, (s, o) => s + o.sellTotal);
  double get todayPaid => orders
      .where((o) => isToday(o.createdAt))
      .fold(0.0, (s, o) => s + o.paid);
  double get todayRemaining => orders
      .where((o) => isToday(o.createdAt))
      .fold(0.0, (s, o) => s + o.remaining);

  double get totalSales => orders.fold(0, (s, o) => s + o.sellTotal);
  double get totalPaid => orders.fold(0, (s, o) => s + o.paid);
  double get totalRemaining => orders.fold(0, (s, o) => s + o.remaining);
  double get totalProfit {
    double p = 0;
    for (final o in orders) {
      final r = recipeById(o.recipeId);
      final calc = calculateBatch(
        recipe: r,
        oatsGrams: 50,
        prices: currentPrices,
      );
      final pkg = packageById(o.packageId);
      p +=
          netProfitPerPack(
            pricePerGram: calc.pricePerGram,
            pkg: pkg,
            settings: settings,
          ) *
          o.qty;
    }
    return p;
  }

  /// تذكيرات قصيرة لسطر التنبيهات في الرئيسية (بلا معرّفات طلبات أو
  /// حالات مطوّلة — التفاصيل الكاملة في شاشتي الطلبات والعملاء).
  List<String> reminders() {
    final out = <String>[];
    for (final o in orders) {
      if (o.remaining > 0) {
        final c = customerById(o.customerId);
        // معرّف الطلب المختصر يبقى في الرسالة (إصلاح 10أ: معرّف قصير
        // مثل o1 لا يكسر substring) — يميّز طلبات العميل الواحد.
        final shortId = o.id.length >= 7 ? o.id.substring(1, 7) : o.id;
        out.add(
          'باقي على ${c?.name ?? 'عميل'}: ${fmtInt(o.remaining)} ر.ي (طلب $shortId)',
        );
      }
      if (o.status != OrderStatus.delivered) {
        final c = customerById(o.customerId);
        out.add('طلب ${c?.name ?? 'عميل'} لم يوصل بعد');
      }
    }
    for (final i in ingredients) {
      if (i.stock <= i.minStock) {
        out.add('المخزون منخفض: ${i.name} — باقي ${fmt(i.stock, 0)} ${i.unit}');
      }
    }
    return out;
  }

  /// تصدير CSV متوافق مع Excel (يُنسخ أو يُحفظ كملف)
  String exportOrdersCsv() {
    final buf = StringBuffer(
      'التاريخ,العميل,الوصفة,العبوة,الكمية,البيع,المدفوع,الباقي,الحالة\n',
    );
    for (final o in orders) {
      final c = customerById(o.customerId);
      buf.writeln(
        '${o.createdAt.toIso8601String().substring(0, 10)},${c?.name ?? ''},${recipeById(o.recipeId).name},${packageById(o.packageId).name},$o.qty,$o.sellTotal,$o.paid,${o.remaining},${o.status.label}',
      );
    }
    buf.writeln('الإجمالي,,,,,$totalSales,$totalPaid,$totalRemaining,');
    return buf.toString();
  }

  /// تقرير نصي جاهز للطباعة / التحويل إلى PDF
  String exportReportText() {
    final buf = StringBuffer();
    buf.writeln('تقرير القرانولا');
    buf.writeln('إجمالي المبيعات: ${fmtInt(totalSales)} ريال');
    buf.writeln('المدفوع: ${fmtInt(totalPaid)} ريال');
    buf.writeln('الباقي على العملاء: ${fmtInt(totalRemaining)} ريال');
    buf.writeln('الربح الصافي التقديري: ${fmtInt(totalProfit)} ريال');
    buf.writeln('عدد الطلبات: ${orders.length}');
    buf.writeln('عدد العملاء: ${customers.length}');
    return buf.toString();
  }
}
