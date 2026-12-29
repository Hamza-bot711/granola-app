// نماذج البيانات — تطابق خطة التطبيق §4 (granola-app-full-plan.md)
// الأسعار بالريال اليمني، من workspace/granola-pricing.md (فواتير 27 ديسمبر 2026)

class Ingredient {
  final String id;
  final String name;
  final String unit; // غ أو مل
  double pricePerGram; // سعر الجرام (أو المل للزيت)
  double stock; // المخزون الحالي بالجرام/مل
  final double minStock; // حد التنبيه
  Ingredient({
    required this.id,
    required this.name,
    required this.unit,
    required this.pricePerGram,
    this.stock = 0,
    this.minStock = 0,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'unit': unit,
    'pricePerGram': pricePerGram,
    'stock': stock,
    'minStock': minStock,
  };

  factory Ingredient.fromJson(Map<String, dynamic> j) => Ingredient(
    id: j['id'] as String,
    name: j['name'] as String,
    unit: j['unit'] as String? ?? 'غ',
    pricePerGram: (j['pricePerGram'] as num).toDouble(),
    stock: (j['stock'] as num?)?.toDouble() ?? 0,
    minStock: (j['minStock'] as num?)?.toDouble() ?? 0,
  );
}

class FlavourItem {
  final String ingredientId;
  final double gramsPer200gBase; // جرام لكل 200غ أساس
  FlavourItem(this.ingredientId, this.gramsPer200gBase);

  Map<String, dynamic> toJson() => {
    'ingredientId': ingredientId,
    'gramsPer200gBase': gramsPer200gBase,
  };

  factory FlavourItem.fromJson(Map<String, dynamic> j) => FlavourItem(
    j['ingredientId'] as String,
    (j['gramsPer200gBase'] as num).toDouble(),
  );
}

class Recipe {
  final String id;
  String name;
  final List<FlavourItem> flavour; // النكهة (فارغة = سادة)
  final double finalWeightPer200gBase; // الوزن النهائي لكل 200غ أساس
  final bool isPlaceholder; // زعتر: كمية وسعر لم يحددا بعد
  Recipe({
    required this.id,
    required this.name,
    required this.flavour,
    required this.finalWeightPer200gBase,
    this.isPlaceholder = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'flavour': flavour.map((f) => f.toJson()).toList(),
    'finalWeightPer200gBase': finalWeightPer200gBase,
    'isPlaceholder': isPlaceholder,
  };

  factory Recipe.fromJson(Map<String, dynamic> j) => Recipe(
    id: j['id'] as String,
    name: j['name'] as String,
    flavour: (j['flavour'] as List? ?? [])
        .map((e) => FlavourItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    finalWeightPer200gBase: (j['finalWeightPer200gBase'] as num).toDouble(),
    isPlaceholder: j['isPlaceholder'] as bool? ?? false,
  );
}

class Package {
  final String id;
  String name;
  double capacityGrams;
  double packageWeightGrams;
  double packagePrice; // سعر شراء العبوة
  double sellPrice; // سعر البيع
  Package({
    required this.id,
    required this.name,
    required this.capacityGrams,
    required this.packageWeightGrams,
    required this.packagePrice,
    required this.sellPrice,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'capacityGrams': capacityGrams,
    'packageWeightGrams': packageWeightGrams,
    'packagePrice': packagePrice,
    'sellPrice': sellPrice,
  };

  factory Package.fromJson(Map<String, dynamic> j) => Package(
    id: j['id'] as String,
    name: j['name'] as String,
    capacityGrams: (j['capacityGrams'] as num).toDouble(),
    packageWeightGrams: (j['packageWeightGrams'] as num?)?.toDouble() ?? 0,
    packagePrice: (j['packagePrice'] as num?)?.toDouble() ?? 0,
    sellPrice: (j['sellPrice'] as num).toDouble(),
  );
}

class Customer {
  final String id;
  String name;
  String phone;
  String location;
  String notes;
  Customer({
    required this.id,
    required this.name,
    this.phone = '',
    this.location = '',
    this.notes = '',
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'phone': phone,
    'location': location,
    'notes': notes,
  };

  /// حمولة المزامنة لجدول customers في Appwrite — بلا id ولا notes.
  Map<String, dynamic> toSyncJson() => {
    'name': name,
    'phone': phone,
    'location': location,
  };

  factory Customer.fromJson(Map<String, dynamic> j) => Customer(
    id: (j['id'] ?? j[r'$id'])?.toString() ?? '',
    name: j['name']?.toString() ?? '',
    phone: j['phone']?.toString() ?? '',
    location: j['location']?.toString() ?? '',
    notes: j['notes']?.toString() ?? '',
  );
}

enum OrderStatus { newOrder, ready, delivered }

extension OrderStatusLabel on OrderStatus {
  String get label {
    switch (this) {
      case OrderStatus.newOrder:
        return 'جديد';
      case OrderStatus.ready:
        return 'جاهز';
      case OrderStatus.delivered:
        return 'تم التوصيل';
    }
  }

  /// القيمة النصية للحالة في Appwrite ('new' / 'ready' / 'delivered').
  String get syncName {
    switch (this) {
      case OrderStatus.newOrder:
        return 'new';
      case OrderStatus.ready:
        return 'ready';
      case OrderStatus.delivered:
        return 'delivered';
    }
  }
}

class OrderItem {
  final String id;
  String customerId;
  String recipeId;
  String packageId;
  int qty;
  double sellTotal;
  double paid;
  double deliveryCost;
  OrderStatus status;
  final DateTime createdAt;
  final String source; // whatsapp_forward أو manual
  /// ملاحظات الطلب — تُحرَّر في نموذج التعديل وتُحفظ محلياً.
  String notes;

  /// بيانات عميل مضمّنة محلياً (من صف Appwrite عند غياب سجل العميل) —
  /// محلية فقط، لا تُرفع في toSyncJson().
  String customerName;
  String customerLocation;
  String customerPhone;

  OrderItem({
    required this.id,
    required this.customerId,
    required this.recipeId,
    required this.packageId,
    required this.qty,
    required this.sellTotal,
    this.paid = 0,
    this.deliveryCost = 0,
    this.status = OrderStatus.newOrder,
    required this.createdAt,
    this.source = 'manual',
    this.notes = '',
    this.customerName = '',
    this.customerLocation = '',
    this.customerPhone = '',
  });
  double get remaining => sellTotal - paid;

  /// تحويل حالة الطلب إلى القيمة النصية المعتمدة في Appwrite.
  static String statusSyncName(OrderStatus status) => status.syncName;

  Map<String, dynamic> toJson() => {
    'id': id,
    'customerId': customerId,
    'recipeId': recipeId,
    'packageId': packageId,
    'qty': qty,
    'sellTotal': sellTotal,
    'paid': paid,
    'deliveryCost': deliveryCost,
    'status': status.index,
    'createdAt': createdAt.toIso8601String(),
    'source': source,
    'notes': notes,
    'customerName': customerName,
    'customerLocation': customerLocation,
    'customerPhone': customerPhone,
  };

  /// حمولة المزامنة لجدول orders في Appwrite — بلا id ولا notes ولا حقول
  /// العميل المضمّنة، والحالة نصية ('new' / 'ready' / 'delivered') لتطابق
  /// مخطط الجدول.
  Map<String, dynamic> toSyncJson() => {
    'customerId': customerId,
    'recipeId': recipeId,
    'packageId': packageId,
    'qty': qty,
    'sellTotal': sellTotal,
    'paid': paid,
    'remaining': remaining,
    'deliveryCost': deliveryCost,
    'status': statusSyncName(status),
    'createdAt': createdAt.toIso8601String(),
    'source': source,
  };

  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
    id: (j['id'] ?? j[r'$id'])?.toString() ?? '',
    // حقول متسامحة: صفوف Appwrite المرفوعة من Muse قد تنقصها الحقول
    // (مثل الطلب التجريبي) — لا نكسر السحب بسببها.
    customerId: j['customerId']?.toString() ?? '',
    recipeId: j['recipeId']?.toString() ?? '',
    packageId: j['packageId']?.toString() ?? '',
    qty: (j['qty'] as num?)?.toInt() ?? 1,
    sellTotal: (j['sellTotal'] as num?)?.toDouble() ?? 0,
    paid: (j['paid'] as num?)?.toDouble() ?? 0,
    deliveryCost: (j['deliveryCost'] as num?)?.toDouble() ?? 0,
    status: _parseStatus(j['status']),
    createdAt: _parseDate(j['createdAt']),
    source: j['source']?.toString() ?? 'manual',
    notes: j['notes']?.toString() ?? '',
    customerName: _firstNonEmptyString([j['customerName']]),
    customerLocation: _firstNonEmptyString([
      j['customerLocation'],
      j['location'],
    ]),
    customerPhone: _firstNonEmptyString([
      j['customerPhone'],
      j['phone'],
    ]),
  );
}

/// يختار أول نص غير فارغ بعد إزالة الفراغات من قائمة مرشّحين.
String _firstNonEmptyString(List<Object?> candidates) {
  for (final c in candidates) {
    if (c == null) continue;
    final s = c.toString().trim();
    if (s.isNotEmpty) return s;
  }
  return '';
}

/// تحليل متسامح لحالة الطلب: رقم (فهرس enum) أو نص («test»/مجهول → جديد،
/// «ready»/«جاهز» → جاهز، «delivered»/«تم التوصيل» → موصّل).
OrderStatus _parseStatus(Object? raw) {
  if (raw is num) {
    final idx = raw.toInt();
    if (idx >= 0 && idx < OrderStatus.values.length) {
      return OrderStatus.values[idx];
    }
    return OrderStatus.newOrder;
  }
  if (raw is String) {
    switch (raw) {
      case 'ready':
      case 'جاهز':
        return OrderStatus.ready;
      case 'delivered':
      case 'تم التوصيل':
        return OrderStatus.delivered;
      default: // 'new', 'test', مجهول → جديد (أمان افتراضي).
        return OrderStatus.newOrder;
    }
  }
  return OrderStatus.newOrder;
}

/// تحليل متسامح للتاريخ: نص ISO8601 أو الآن عند الغياب/الفساد.
DateTime _parseDate(Object? raw) {
  if (raw is String) {
    try {
      return DateTime.parse(raw);
    } catch (_) {
      return DateTime.now();
    }
  }
  return DateTime.now();
}

/// طلب متأخر: لم يُوصل بعد ومرّ على إنشائه أكثر من [threshold].
bool orderIsLate(
  OrderItem o, {
  Duration threshold = const Duration(hours: 48),
}) =>
    o.status != OrderStatus.delivered &&
    DateTime.now().difference(o.createdAt) > threshold;

class Payment {
  final String id;
  final String orderId;
  final double amount;
  final DateTime date;
  final String method;
  Payment({
    required this.id,
    required this.orderId,
    required this.amount,
    required this.date,
    this.method = 'نقدي',
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'orderId': orderId,
    'amount': amount,
    'date': date.toIso8601String(),
    'method': method,
  };

  /// حمولة المزامنة لجدول payments في Appwrite — بلا id.
  Map<String, dynamic> toSyncJson() => {
    'orderId': orderId,
    'amount': amount,
    'date': date.toIso8601String(),
    'method': method,
  };

  factory Payment.fromJson(Map<String, dynamic> j) => Payment(
    id: j['id'] as String,
    orderId: j['orderId'] as String,
    amount: (j['amount'] as num).toDouble(),
    date: DateTime.parse(j['date'] as String),
    method: j['method'] as String? ?? 'نقدي',
  );
}

class Invoice {
  final String id;
  final String ingredientId;
  final String supplier;
  final double qty;
  final double totalPrice;
  final DateTime date;
  Invoice({
    required this.id,
    required this.ingredientId,
    this.supplier = '',
    required this.qty,
    required this.totalPrice,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'ingredientId': ingredientId,
    'supplier': supplier,
    'qty': qty,
    'totalPrice': totalPrice,
    'date': date.toIso8601String(),
  };

  /// حمولة المزامنة لجدول invoices في Appwrite — بلا id.
  Map<String, dynamic> toSyncJson() => {
    'ingredientId': ingredientId,
    'supplier': supplier,
    'qty': qty,
    'totalPrice': totalPrice,
    'date': date.toIso8601String(),
  };

  factory Invoice.fromJson(Map<String, dynamic> j) => Invoice(
    id: j['id'] as String,
    ingredientId: j['ingredientId'] as String,
    supplier: j['supplier'] as String? ?? '',
    qty: (j['qty'] as num).toDouble(),
    totalPrice: (j['totalPrice'] as num).toDouble(),
    date: DateTime.parse(j['date'] as String),
  );
}

/// إعدادات التكاليف الإضافية — من granola-pricing.md §6
/// + تفعيلات إشعارات الجهاز (أربع حالات، اعتماد حمزة 2026-12-27).
class Settings {
  double stickerCost = 7.64; // لواصق للعبوة (كبير 5.56 + صغير 2.08)
  double packagingExtra = 110; // تغليف إضافي 100–120، الوسط 110
  double deliveryPerOrder = 833; // توصيل 667–1000 للطلب، الوسط 833
  double electricityPerPack = 1.5; // كهرباء ~1–2 ريال للعبوة
  double labourAvg = 0; // متوسط الأتعاب للعبوة — لم يحدد بعد

  // تفعيلات الإشعارات (flutter_local_notifications).
  bool notifyLowStock = true; // صنف تحت الحد الأدنى
  bool notifyOrders = true; // طلب جديد / غير موصَّل
  bool notifyPayments = true; // متبقٍ / متأخر على الطلبات
  bool notifyDelivery = true; // جهوزية للتسليم أو التسليم

  Settings();

  Map<String, dynamic> toJson() => {
    'stickerCost': stickerCost,
    'packagingExtra': packagingExtra,
    'deliveryPerOrder': deliveryPerOrder,
    'electricityPerPack': electricityPerPack,
    'labourAvg': labourAvg,
    'notifyLowStock': notifyLowStock,
    'notifyOrders': notifyOrders,
    'notifyPayments': notifyPayments,
    'notifyDelivery': notifyDelivery,
  };

  factory Settings.fromJson(Map<String, dynamic> j) {
    final s = Settings();
    s.stickerCost = (j['stickerCost'] as num?)?.toDouble() ?? s.stickerCost;
    s.packagingExtra =
        (j['packagingExtra'] as num?)?.toDouble() ?? s.packagingExtra;
    s.deliveryPerOrder =
        (j['deliveryPerOrder'] as num?)?.toDouble() ?? s.deliveryPerOrder;
    s.electricityPerPack =
        (j['electricityPerPack'] as num?)?.toDouble() ?? s.electricityPerPack;
    s.labourAvg = (j['labourAvg'] as num?)?.toDouble() ?? s.labourAvg;
    s.notifyLowStock = j['notifyLowStock'] as bool? ?? s.notifyLowStock;
    s.notifyOrders = j['notifyOrders'] as bool? ?? s.notifyOrders;
    s.notifyPayments = j['notifyPayments'] as bool? ?? s.notifyPayments;
    s.notifyDelivery = j['notifyDelivery'] as bool? ?? s.notifyDelivery;
    return s;
  }
}
