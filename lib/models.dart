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
}

class FlavourItem {
  final String ingredientId;
  final double gramsPer200gBase; // جرام لكل 200غ أساس
  FlavourItem(this.ingredientId, this.gramsPer200gBase);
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
}

class OrderItem {
  final String id;
  final String customerId;
  final String recipeId;
  final String packageId;
  final int qty;
  final double sellTotal;
  double paid;
  final double deliveryCost;
  OrderStatus status;
  final DateTime createdAt;
  final String source; // whatsapp_forward أو manual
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
  });
  double get remaining => sellTotal - paid;
}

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
}

/// إعدادات التكاليف الإضافية — من granola-pricing.md §6
class Settings {
  double stickerCost = 7.64; // لواصق للعبوة (كبير 5.56 + صغير 2.08)
  double packagingExtra = 110; // تغليف إضافي 100–120، الوسط 110
  double deliveryPerOrder = 833; // توصيل 667–1000 للطلب، الوسط 833
  double electricityPerPack = 1.5; // كهرباء ~1–2 ريال للعبوة
  double labourAvg = 0; // متوسط الأتعاب للعبوة — لم يحدد بعد
}
