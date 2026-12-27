// خطة الإنتاج من المخزون الحالي — منطق نقي قابل للاختبار.
// لكل وصفة × عبوة: كم عبوة يمكن إنتاجها اليوم بأقل مكوّن متاح
// (القيد هو المكوّن الذي ينفد أولاً). تُعرض في شاشة المخزون.

import 'calculator.dart';
import 'models.dart';
import 'store.dart';

/// صف واحد في خطة الإنتاج.
class ProductionRow {
  final Recipe recipe;
  final Package pkg;

  /// أقصى عدد عبوات يمكن إنتاجها من المخزون الحالي (0 = لا يوجد).
  final int packs;

  /// اسم المكوّن الذي يفرض القيد (ينفد أولاً) — null إن لم توجد مكونات.
  final String? limitingIngredient;

  const ProductionRow({
    required this.recipe,
    required this.pkg,
    required this.packs,
    this.limitingIngredient,
  });
}

/// يحسب خطة الإنتاج لكل (وصفة × عبوة) من المخزون الحالي.
///
/// الاستهلاك لعبوة واحدة = orderUsage(recipe, pkg, 1). عدد العبوات
/// = أقل (مخزون المكوّن ÷ استهلاكه) على كل المكونات المطلوبة.
List<ProductionRow> productionPlan(AppStore store) {
  final rows = <ProductionRow>[];
  for (final r in store.recipes) {
    for (final p in store.packages) {
      final usage = orderUsage(recipe: r, pkg: p, qty: 1);
      if (usage.isEmpty) {
        rows.add(ProductionRow(recipe: r, pkg: p, packs: 0));
        continue;
      }
      int best = 1 << 30;
      String? limiting;
      usage.forEach((id, grams) {
        if (grams <= 0) return;
        final ing = store.ingredientById(id);
        if (ing == null) return;
        final n = (ing.stock / grams).floor();
        if (n < best) {
          best = n;
          limiting = ing.name;
        }
      });
      rows.add(
        ProductionRow(
          recipe: r,
          pkg: p,
          packs: best == (1 << 30) ? 0 : best,
          limitingIngredient: limiting,
        ),
      );
    }
  }
  return rows;
}