// تقارير الفترة + الملخص النهائي — المنطق النقي (حَبّة C3).
//
// الملخص النهائي: شاشة واحدة تجمع كل أرقام صاحب المشروع، وكل رقم هنا
// مشتق من نفس مصدر البيانات في التطبيق (AppStore) ومن نفس دوال الحاسبة
// (calculateBatch / netProfitPerPack) — فلا أرقام معزولة ولا ازدواج مصدر.
//
// فترات التقرير: يوم / أسبوع / شهر — كل رقم (مبيعات، ربح، أرصدة، تسليمات،
// ربحية وصفة/عبوة) يُحسب على طلبات الفترة فقط، عدا الأرصدة الإجمالية.
//
// قراءة «للمسلم»: الملخص نهائي لصاحب المشروع العربي المسلم (وليس حاسبة
// زكاة) — قرار موثّق في بطاقة C3.

import 'calculator.dart';
import 'models.dart';
import 'store.dart';

/// فترات التقرير (موكأب f8: اليوم / الأسبوع / الشهر).
enum ReportPeriod { day, week, month }

extension ReportPeriodLabel on ReportPeriod {
  String get label {
    switch (this) {
      case ReportPeriod.day:
        return 'اليوم';
      case ReportPeriod.week:
        return 'الأسبوع';
      case ReportPeriod.month:
        return 'الشهر';
    }
  }
}

/// بداية الفترة نسبةً إلى [now] (افتراضياً الآن).
/// اليوم = منتصف الليل، الأسبوع = بداية الأسبوع (الاثنين)، الشهر = اليوم 1.
DateTime periodStart(ReportPeriod period, {DateTime? now}) {
  final n = now ?? DateTime.now();
  switch (period) {
    case ReportPeriod.day:
      return DateTime(n.year, n.month, n.day);
    case ReportPeriod.week:
      final monday = n.subtract(Duration(days: n.weekday - DateTime.monday));
      return DateTime(monday.year, monday.month, monday.day);
    case ReportPeriod.month:
      return DateTime(n.year, n.month);
  }
}

/// ربح صافي تقديري لطلب واحد — نفس دالة الحاسبة (netProfitPerPack)
/// مع سعر الجرام الحالي من المخزن. مصدر وحيد لكل أرقام الربح.
double orderProfit(AppStore store, OrderItem o) {
  final calc = calculateBatch(
    recipe: store.recipeById(o.recipeId),
    oatsGrams: 50,
    prices: store.currentPrices,
  );
  return netProfitPerPack(
    pricePerGram: calc.pricePerGram,
    pkg: store.packageById(o.packageId),
    settings: store.settings,
  ) *
      o.qty;
}

/// بند تجميعي: ربحية وصفة أو عبوة أو عميل داخل الفترة.
class AggRow {
  AggRow({required this.name, required this.qty, required this.sales, required this.profit});
  final String name;
  final int qty;
  final double sales;
  final double profit;
}

/// تقرير فترة كامل — كل الأرقام من نفس مصدر البيانات (AppStore + الحاسبة).
class PeriodReport {
  PeriodReport({
    required this.period,
    required this.from,
    required this.orders,
    required this.totalSales,
    required this.totalPaid,
    required this.totalRemaining,
    required this.totalProfit,
    required this.deliveredCount,
    required this.pendingCount,
    required this.byRecipe,
    required this.byPackage,
    required this.customerBalances,
    required this.paymentsInPeriod,
  });

  final ReportPeriod period;
  final DateTime from;

  /// طلبات الفترة (مرتبة تنازلياً بالتاريخ).
  final List<OrderItem> orders;

  /// إجمالي مبيعات الفترة.
  final double totalSales;

  /// المسدد من طلبات الفترة.
  final double totalPaid;

  /// الباقي على العملاء من طلبات الفترة.
  final double totalRemaining;

  /// صافي ربح الفترة (مجموع orderProfit لطلبات الفترة).
  final double totalProfit;

  /// الطلبات المسلَّمة ضمن الفترة.
  final int deliveredCount;

  /// الطلبات غير المسلَّمة (جديد/جاهز) ضمن الفترة.
  final int pendingCount;

  /// ربحية كل وصفة داخل الفترة (مرتبة بالأرباح تنازلياً).
  final List<AggRow> byRecipe;

  /// ربحية كل عبوة داخل الفترة (مرتبة بالأرباح تنازلياً).
  final List<AggRow> byPackage;

  /// أرصدة العملاء — إجمالية (ليست الفترة): كل عميل عليه باقي > 0.
  final List<AggRow> customerBalances;

  /// المدفوعات المسجّلة داخل الفترة (متابعة المدفوعات).
  final List<Payment> paymentsInPeriod;
}

PeriodReport buildPeriodReport(AppStore store, ReportPeriod period, {DateTime? now}) {
  final from = periodStart(period, now: now);
  final orders =
      store.orders.where((o) => !o.createdAt.isBefore(from)).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  double sales = 0, paid = 0, remaining = 0, profit = 0;
  int delivered = 0, pending = 0;
  final recipeAgg = <String, _AggAcc>{};
  final packageAgg = <String, _AggAcc>{};

  for (final o in orders) {
    sales += o.sellTotal;
    paid += o.paid;
    remaining += o.remaining;
    final p = orderProfit(store, o);
    profit += p;
    if (o.status == OrderStatus.delivered) {
      delivered++;
    } else {
      pending++;
    }
    final rName = store.recipeById(o.recipeId).name;
    recipeAgg.putIfAbsent(rName, () => _AggAcc(rName))._add(
      qty: o.qty,
      sales: o.sellTotal,
      profit: p,
    );
    final pName = store.packageById(o.packageId).name;
    packageAgg.putIfAbsent(pName, () => _AggAcc(pName))._add(
      qty: o.qty,
      sales: o.sellTotal,
      profit: p,
    );
  }

  // أرصدة العملاء (إجمالية — كل عميل له طلبات بباقي > 0).
  final balances = <String, double>{};
  for (final o in store.orders) {
    if (o.remaining <= 0) continue;
    final c = store.customerById(o.customerId);
    if (c == null) continue;
    balances[c.name] = (balances[c.name] ?? 0) + o.remaining;
  }

  final payments =
      store.payments.where((p) => !p.date.isBefore(from)).toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  List<AggRow> finalize(Map<String, _AggAcc> acc) => acc.values
      .map((a) => AggRow(name: a.name, qty: a.qty, sales: a.sales, profit: a.profit))
      .toList()
    ..sort((a, b) => b.profit.compareTo(a.profit));

  return PeriodReport(
    period: period,
    from: from,
    orders: orders,
    totalSales: sales,
    totalPaid: paid,
    totalRemaining: remaining,
    totalProfit: profit,
    deliveredCount: delivered,
    pendingCount: pending,
    byRecipe: finalize(recipeAgg),
    byPackage: finalize(packageAgg),
    customerBalances: balances.entries
        .map((e) => AggRow(name: e.key, qty: 0, sales: 0, profit: e.value))
        .toList()
      ..sort((a, b) => b.profit.compareTo(a.profit)),
    paymentsInPeriod: payments,
  );
}

/// مُجمِّع داخلي (AggRow نهائي الحقول — نجمع هنا ثم نبني).
class _AggAcc {
  _AggAcc(this.name);
  final String name;
  int qty = 0;
  double sales = 0;
  double profit = 0;
  void _add({required int qty, required double sales, required double profit}) {
    this.qty += qty;
    this.sales += sales;
    this.profit += profit;
  }
}

/// الملخص النهائي لصاحب المشروع — كل رقم مربوط بمصدره:
/// المبيعات/الربح/الأرصدة من AppStore (نفس دوال الحاسبة)، والتسليمات
/// من حالة الطلبات، والمخزون المنخفض من ingredient.stock <= minStock.
class OwnerSummary {
  OwnerSummary({
    required this.totalSales,
    required this.totalPaid,
    required this.totalRemaining,
    required this.totalProfit,
    required this.ordersCount,
    required this.deliveredCount,
    required this.pendingCount,
    required this.customersCount,
    required this.customersWithBalance,
    required this.lowStockItems,
    required this.paidOrdersCount,
    required this.unpaidOrdersCount,
    required this.recentPayments,
  });

  factory OwnerSummary.fromStore(AppStore store) => OwnerSummary(
    totalSales: store.totalSales,
    totalPaid: store.totalPaid,
    totalRemaining: store.totalRemaining,
    totalProfit: store.totalProfit,
    ordersCount: store.orders.length,
    deliveredCount:
        store.orders.where((o) => o.status == OrderStatus.delivered).length,
    pendingCount:
        store.orders.where((o) => o.status != OrderStatus.delivered).length,
    customersCount: store.customers.length,
    customersWithBalance: store.orders
        .where((o) => o.remaining > 0)
        .map((o) => o.customerId)
        .toSet()
        .length,
    lowStockItems: store.lowStock,
    paidOrdersCount:
        store.orders.where((o) => o.remaining <= 0).length,
    unpaidOrdersCount:
        store.orders.where((o) => o.remaining > 0).length,
    recentPayments: (() {
      final p = List<Payment>.from(store.payments)
        ..sort((a, b) => b.date.compareTo(a.date));
      return p.take(10).toList();
    })(),
  );

  final double totalSales;
  final double totalPaid;
  final double totalRemaining;
  final double totalProfit;
  final int ordersCount;
  final int deliveredCount;
  final int pendingCount;
  final int customersCount;
  final int customersWithBalance;
  final List<Ingredient> lowStockItems;
  final int paidOrdersCount;
  final int unpaidOrdersCount;
  final List<Payment> recentPayments;
}