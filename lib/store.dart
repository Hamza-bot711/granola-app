// مخزن البيانات في الذاكرة — المرحلة 1 + نواة المرحلة 2.
// يعمل بدون إنترنت. المزامنة مع Appwrite تتم لاحقاً عند إدخال بيانات
// الاعتماد الحقيقية في appwrite_config.dart (انظر AppwriteConfig.isConfigured).
// التصدير: CSV متوافق مع Excel + تقرير نصي جاهز للطباعة/PDF.

import 'calculator.dart';
import 'models.dart';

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
      ingredients.add(Ingredient(
        id: s.$1,
        name: s.$2,
        unit: s.$3,
        pricePerGram: s.$4,
        stock: s.$5,
        minStock: s.$6,
      ));
    }
  }

  /// أسعار الجرام الحالية (من الفواتير) — تُستخدم في الحاسبة،
  /// فإذا تغيّر سعر صنف، تتغير كل الحسابات والعروض تلقائياً.
  Map<String, double> get currentPrices =>
      {for (final i in ingredients) i.id: i.pricePerGram};

  Recipe recipeById(String id) =>
      recipes.firstWhere((r) => r.id == id, orElse: () => recipes.first);
  Package packageById(String id) =>
      packages.firstWhere((p) => p.id == id, orElse: () => packages.first);
  Customer? customerById(String id) {
    for (final c in customers) {
      if (c.id == id) return c;
    }
    return null;
  }

  String _newId(String prefix) =>
      '$prefix${DateTime.now().millisecondsSinceEpoch}';

  Customer addCustomer(String name, String phone, String location) {
    final c = Customer(
        id: _newId('c'), name: name, phone: phone, location: location);
    customers.add(c);
    return c;
  }

  OrderItem addOrder({
    required String customerId,
    required String recipeId,
    required String packageId,
    required int qty,
    required double paid,
    double deliveryCost = 0,
    String source = 'manual',
  }) {
    final pkg = packageById(packageId);
    final o = OrderItem(
      id: _newId('o'),
      customerId: customerId,
      recipeId: recipeId,
      packageId: packageId,
      qty: qty,
      sellTotal: pkg.sellPrice * qty,
      paid: paid,
      deliveryCost: deliveryCost,
      createdAt: DateTime.now(),
      source: source,
    );
    orders.add(o);
    return o;
  }

  void addPayment(String orderId, double amount, [String method = 'نقدي']) {
    payments.add(Payment(
        id: _newId('p'),
        orderId: orderId,
        amount: amount,
        date: DateTime.now(),
        method: method));
    for (final o in orders) {
      if (o.id == orderId) o.paid += amount;
    }
  }

  void addInvoice(String ingredientId, String supplier, double qty,
      double totalPrice) {
    invoices.add(Invoice(
        id: _newId('i'),
        ingredientId: ingredientId,
        supplier: supplier,
        qty: qty,
        totalPrice: totalPrice,
        date: DateTime.now()));
    // تحديث سعر الجرام من الفاتورة الجديدة — تتغير كل الحسابات تلقائياً
    for (final ing in ingredients) {
      if (ing.id == ingredientId && qty > 0) {
        ing.pricePerGram = totalPrice / qty;
        ing.stock += qty;
      }
    }
  }

  // ---- التقارير ----
  double get totalSales =>
      orders.fold(0, (s, o) => s + o.sellTotal);
  double get totalPaid => orders.fold(0, (s, o) => s + o.paid);
  double get totalRemaining => orders.fold(0, (s, o) => s + o.remaining);
  double get totalProfit {
    double p = 0;
    for (final o in orders) {
      final r = recipeById(o.recipeId);
      final calc = calculateBatch(
          recipe: r, oatsGrams: 50, prices: currentPrices);
      final pkg = packageById(o.packageId);
      p += netProfitPerPack(
              pricePerGram: calc.pricePerGram, pkg: pkg, settings: settings) *
          o.qty;
    }
    return p;
  }

  /// تذكيرات: عملاء عليهم باقي، مكونات منخفضة، طلبات لم توصل
  List<String> reminders() {
    final out = <String>[];
    for (final o in orders) {
      if (o.remaining > 0) {
        final c = customerById(o.customerId);
        out.add(
            'باقي على ${c?.name ?? 'عميل'}: ${fmtInt(o.remaining)} ريال (طلب ${o.id.substring(1, 7)})');
      }
      if (o.status != OrderStatus.delivered) {
        final c = customerById(o.customerId);
        out.add(
            'طلب لم يوصل بعد: ${c?.name ?? 'عميل'} — ${o.status.label}');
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
    final buf = StringBuffer('التاريخ,العميل,الوصفة,العبوة,الكمية,البيع,المدفوع,الباقي,الحالة\n');
    for (final o in orders) {
      final c = customerById(o.customerId);
      buf.writeln(
          '${o.createdAt.toIso8601String().substring(0, 10)},${c?.name ?? ''},${recipeById(o.recipeId).name},${packageById(o.packageId).name},$o.qty,$o.sellTotal,$o.paid,${o.remaining},${o.status.label}');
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
