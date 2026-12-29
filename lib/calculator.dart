// حاسبة القرانولا — المنطق النقي (بدون واجهة)، مطابق لـ granola-pricing.md
// القاعدة الذهبية: عامل التكبير = شوفان_جديد / 50
// كل مكونات الأساس تُضرب في نفس العامل (بنفس النسبة الإجمالية)، وليس +1غ لكل مكون.
// مثال: شوفان 50 → 51 (+2%): يقطين 30 → 30.6، دوار الشمس 25 → 25.5، لوز 30 → 30.6،
// سمسم أبيض 20 → 20.4، عين جمل 30 → 30.6، سمسم أسود 15 → 15.3، زيت 30 → 30.6 مل.

import 'models.dart';

/// مكون أساس مرجعي (لكل 200غ أساس)
class BaseIngredient {
  final String id;
  final String name;
  final double refGrams; // لكل 200غ أساس
  final double pricePerGram;
  final String unit;
  const BaseIngredient(
    this.id,
    this.name,
    this.refGrams,
    this.pricePerGram, [
    this.unit = 'غ',
  ]);
}

const List<BaseIngredient> baseIngredients = [
  BaseIngredient('oats', 'شوفان', 50, 9.00),
  BaseIngredient('pumpkin', 'بذور اليقطين', 30, 11.31),
  BaseIngredient('sunflower', 'بذور دوار الشمس', 25, 7.07),
  BaseIngredient('almond', 'لوز', 30, 19.80),
  BaseIngredient('white_sesame', 'سمسم أبيض', 20, 7.11),
  BaseIngredient('walnut', 'عين الجمل', 30, 14.49),
  BaseIngredient('black_sesame', 'سمسم أسود', 15, 5.75),
];

const double oilRefMl = 30; // مل لكل 200غ أساس
const double oilPricePerMl = 24.33;
const double baseRefGrams = 200;

/// نتيجة الحسبة لدفعة واحدة
class CalcResult {
  final double oatsGrams;
  final double factor;
  final Map<String, double> grams; // جرام كل مكون (بما فيه الزيت بالمل)
  final Map<String, double> costs; // تكلفة كل مكون
  final double baseCost; // أساس + زيت
  final double flavourCost;
  final double totalCost;
  final double finalWeight;
  final double pricePerGram;
  CalcResult({
    required this.oatsGrams,
    required this.factor,
    required this.grams,
    required this.costs,
    required this.baseCost,
    required this.flavourCost,
    required this.totalCost,
    required this.finalWeight,
    required this.pricePerGram,
  });
}

/// الوزن الجاف المرجعي للوصفة لكل 200غ أساس (الأساس + مكونات النكهة، بدون الزيت).
double recipeDryWeight(Recipe r) =>
    r.flavour.fold(baseRefGrams, (sum, f) => sum + f.gramsPer200gBase);

/// عدد العبوات الكاملة التي تنتجها دفعة بوزن نهائي معيّن لكل عبوة.
Map<Package, int> batchYield(double finalWeight, List<Package> packages) {
  final out = <Package, int>{};
  for (final pkg in packages) {
    if (pkg.capacityGrams <= 0) continue;
    out[pkg] = finalWeight <= 0 ? 0 : (finalWeight / pkg.capacityGrams).floor();
  }
  return out;
}

/// يحسب دفعة كاملة لوصفة معينة، بناءً على كمية الشوفان المطلوبة.
/// [oatsGrams] كمية الشوفان بالجرام (الافتراضي 50). [prices] أسعار الجرام
/// الحالية (من الفواتير) — إن تغيّرت الأسعار، تتغير كل الحسابات تلقائياً.
CalcResult calculateBatch({
  required Recipe recipe,
  required double oatsGrams,
  Map<String, double>? prices,
}) {
  final factor = oatsGrams / 50;
  final grams = <String, double>{};
  final costs = <String, double>{};
  double baseCost = 0;
  for (final b in baseIngredients) {
    final g = b.refGrams * factor;
    final price = prices?[b.id] ?? b.pricePerGram;
    grams[b.id] = g;
    costs[b.id] = g * price;
    baseCost += g * price;
  }
  final oilMl = oilRefMl * factor;
  final oilPrice = prices?['oil'] ?? oilPricePerMl;
  grams['oil'] = oilMl;
  costs['oil'] = oilMl * oilPrice;
  baseCost += oilMl * oilPrice;

  double flavourCost = 0;
  for (final f in recipe.flavour) {
    final g = f.gramsPer200gBase * factor;
    final price = prices?[f.ingredientId] ?? _flavourPrice(f.ingredientId);
    grams[f.ingredientId] = g;
    costs[f.ingredientId] = g * price;
    flavourCost += g * price;
  }
  final totalCost = baseCost + flavourCost;
  final finalWeight = recipeDryWeight(recipe) * factor;
  return CalcResult(
    oatsGrams: oatsGrams,
    factor: factor,
    grams: grams,
    costs: costs,
    baseCost: baseCost,
    flavourCost: flavourCost,
    totalCost: totalCost,
    finalWeight: finalWeight,
    pricePerGram: finalWeight > 0 ? totalCost / finalWeight : 0,
  );
}

/// أسعار النكهات المرجعية (من granola-pricing.md §2)
double _flavourPrice(String id) {
  switch (id) {
    case 'raisin':
      return 24.72;
    case 'date_molasses':
      return 8.00;
    case 'choc_mega':
      return 15.15;
    case 'choc_belgian':
      return 19.67;
    case 'choc_raw':
      return 10.53;
    case 'cherry':
      return 23.91;
    case 'peach':
      return 17.72;
    case 'apple_dried':
      return 15.74;
    case 'mango_dried':
      return 16.81;
    case 'fruit_flakes':
      return 31.14;
    default:
      return 0;
  }
}

/// أسماء النكهات المرجعية (مطابقة لبذرة المخزن في store.dart)
String _flavourName(String id) {
  switch (id) {
    case 'raisin':
      return 'زبيب';
    case 'date_molasses':
      return 'دبس التمر';
    case 'choc_mega':
      return 'قالب شوكولاتة ميجا';
    case 'choc_belgian':
      return 'شوكولاتة بلجيكي';
    case 'choc_raw':
      return 'شوكولاتة خام';
    case 'cherry':
      return 'كرز مجفف';
    case 'peach':
      return 'خوخ مجفف';
    case 'apple_dried':
      return 'تفاح مجفف';
    case 'mango_dried':
      return 'منجا مجفف';
    case 'fruit_flakes':
      return 'رقائق الفواكه';
    default:
      return id;
  }
}

/// كل المكوّنات الصالحة كمحرِّك لدفعة وصفة معيّنة:
/// مكونات الأساس (7) + الزيت (بالمل) + نكهات الوصفة — بلا تكرار.
List<BaseIngredient> driverOptions(Recipe recipe) {
  final seen = <String>{};
  final out = <BaseIngredient>[];
  for (final b in baseIngredients) {
    if (seen.add(b.id)) out.add(b);
  }
  if (seen.add('oil')) {
    out.add(
      const BaseIngredient(
        'oil',
        'زيت جوز هند عضوي',
        oilRefMl,
        oilPricePerMl,
        'مل',
      ),
    );
  }
  for (final f in recipe.flavour) {
    if (f.gramsPer200gBase <= 0) continue;
    if (!seen.add(f.ingredientId)) continue;
    out.add(
      BaseIngredient(
        f.ingredientId,
        _flavourName(f.ingredientId),
        f.gramsPer200gBase,
        _flavourPrice(f.ingredientId),
      ),
    );
  }
  return out;
}

/// الوصفات الافتراضية (من granola-pricing.md §3)
List<Recipe> defaultRecipes() => [
  Recipe(id: 'plain', name: 'سادة', flavour: [], finalWeightPer200gBase: 200),
  Recipe(
    id: 'raisin',
    name: 'زبيب + دبس تمر',
    flavour: [FlavourItem('raisin', 40), FlavourItem('date_molasses', 60)],
    finalWeightPer200gBase: 300,
  ),
  Recipe(
    id: 'chocolate',
    name: 'شوكولاتة (ميجا + بلجيكي)',
    flavour: [FlavourItem('choc_mega', 60), FlavourItem('choc_belgian', 60)],
    finalWeightPer200gBase: 320,
  ),
  Recipe(
    id: 'fruits',
    name: 'فواكه مجففة',
    flavour: [
      FlavourItem('cherry', 40),
      FlavourItem('peach', 30),
      FlavourItem('apple_dried', 30),
      FlavourItem('mango_dried', 25),
      FlavourItem('fruit_flakes', 20),
    ],
    finalWeightPer200gBase: 345,
  ),
  Recipe(id: 'zaatar', name: 'زعتر', flavour: [], finalWeightPer200gBase: 200),
];

/// العبوات الافتراضية (من granola-pricing.md §5)
List<Package> defaultPackages() => [
  Package(
    id: 'round',
    name: 'عبوة دائرية',
    capacityGrams: 140,
    packageWeightGrams: 8,
    packagePrice: 70,
    sellPrice: 6000,
  ),
  Package(
    id: 'long',
    name: 'عبوة طويلة',
    capacityGrams: 100,
    packageWeightGrams: 18,
    packagePrice: 333,
    sellPrice: 5000,
  ),
  Package(
    id: 'brown',
    name: 'كيس بني',
    capacityGrams: 160,
    packageWeightGrams: 6.5,
    packagePrice: 140,
    sellPrice: 8000,
  ),
  Package(
    id: 'transparent',
    name: 'كيس شفاف 35غ (مجموعة 5)',
    capacityGrams: 175, // 5 × 35غ
    packageWeightGrams: 0,
    packagePrice: 175, // 5 × 35
    sellPrice: 3500,
  ),
];

/// تكلفة عبوة واحدة = سعر الجرام × السعة + سعر العبوة
double packCost(double pricePerGram, Package pkg) =>
    pricePerGram * pkg.capacityGrams + pkg.packagePrice;

/// استهلاك المكونات لطلب كامل (يُخصم من المخزون عند تسجيل الطلب).
///
/// العامل = الوزن الكلي المطلوب (سعة العبوة × الكمية) ÷ الوزن النهائي
/// للوصفة لكل 200غ أساس. كل مكونات الأساس (+ الزيت) تُضرب في نفس العامل،
/// ومكونات النكهة تُحسب بنفس الطريقة وتُجمَع إن تكررت.
Map<String, double> orderUsage({
  required Recipe recipe,
  required Package pkg,
  required int qty,
}) {
  final usage = <String, double>{};
  if (recipe.finalWeightPer200gBase <= 0 || qty <= 0) return usage;
  final factor = (pkg.capacityGrams * qty) / recipe.finalWeightPer200gBase;
  for (final b in baseIngredients) {
    usage[b.id] = (usage[b.id] ?? 0) + b.refGrams * factor;
  }
  usage['oil'] = oilRefMl * factor;
  for (final f in recipe.flavour) {
    usage[f.ingredientId] =
        (usage[f.ingredientId] ?? 0) + f.gramsPer200gBase * factor;
  }
  return usage;
}

/// الربح الصافي للعبوة = البيع − (مكونات + عبوة + لواصق + تغليف + توصيل + كهرباء + أتعاب)
double netProfitPerPack({
  required double pricePerGram,
  required Package pkg,
  required Settings settings,
}) =>
    pkg.sellPrice -
    packCost(pricePerGram, pkg) -
    settings.stickerCost -
    settings.packagingExtra -
    settings.deliveryPerOrder -
    settings.electricityPerPack -
    settings.labourAvg;

String fmt(double v, [int digits = 2]) => v.toStringAsFixed(digits);
String fmtInt(double v) => v
    .toStringAsFixed(0)
    .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
