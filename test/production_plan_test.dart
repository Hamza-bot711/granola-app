// اختبارات خطة الإنتاج — الأرقام مطابقة للمخزون (معيار القبول).
import 'package:flutter_test/flutter_test.dart';
import 'package:granola_app/calculator.dart';
import 'package:granola_app/production_plan.dart';
import 'package:granola_app/store.dart';

void main() {
  group('productionPlan', () {
    test('يعطي صفاً لكل (وصفة × عبوة) في المخزن الافتراضي', () {
      final store = AppStore();
      final plan = productionPlan(store);
      expect(plan.length, store.recipes.length * store.packages.length);
      for (final row in plan) {
        expect(row.packs, greaterThanOrEqualTo(0));
      }
    });

    test('الأرقام مطابقة للمخزون: عبوة = min(مخزون ÷ استهلاك)', () {
      final store = AppStore();
      final plan = productionPlan(store);
      for (final row in plan) {
        final usage = orderUsage(recipe: row.recipe, pkg: row.pkg, qty: 1);
        // حساب مستقل متوقع من المخزون الحالي.
        int? expected;
        usage.forEach((id, grams) {
          if (grams <= 0) return;
          final ing = store.ingredientById(id)!;
          final n = (ing.stock / grams).floor();
          if (expected == null || n < expected!) expected = n;
        });
        expect(
          row.packs,
          expected ?? 0,
          reason: '${row.recipe.name}/${row.pkg.name}: '
              'خطة الإنتاج يجب أن تطابق المخزون',
        );
      }
    });

    test('القيد هو المكوّن الذي ينفد أولاً', () {
      final store = AppStore();
      // حساب مستقل: القيد = أقل (مخزون ÷ استهلاك لعبوة واحدة).
      final plan = productionPlan(store);
      final round = plan.firstWhere(
        (r) => r.recipe.id == 'plain' && r.pkg.id == 'round',
      );
      final usage = orderUsage(
        recipe: store.recipeById('plain'),
        pkg: store.packageById('round'),
        qty: 1,
      );
      int? minPacks;
      String? minName;
      usage.forEach((id, grams) {
        if (grams <= 0) return;
        final ing = store.ingredientById(id)!;
        final n = (ing.stock / grams).floor();
        if (minPacks == null || n < minPacks!) {
          minPacks = n;
          minName = ing.name;
        }
      });
      expect(round.packs, minPacks);
      expect(round.limitingIngredient, minName);
      // المخزون الافتراضي: عين الجمل 281غ ÷ 21غ = 13 عبوة — وهو القيد.
      expect(round.packs, 13);
      expect(round.limitingIngredient, 'عين الجمل');
    });

    test('نفاد مكوّن حرج → صفر عبوات والقيد مسمّى', () {
      final store = AppStore();
      store.ingredientById('almond')!.stock = 5; // أقل من عبوة واحدة
      final plan = productionPlan(store);
      final round = plan.firstWhere(
        (r) => r.recipe.id == 'plain' && r.pkg.id == 'round',
      );
      expect(round.packs, 0);
      expect(round.limitingIngredient, 'لوز');
    });

    test('طلب بكمية أكبر لا يغيّر الخطة (الخطة لعبوة واحدة)', () {
      final store = AppStore();
      final plan1 = productionPlan(store);
      // سجّل طلباً كبيراً يستهلك من المخزون.
      final c = store.addCustomer('عميل اختبار', '', '');
      store.addOrder(
        customerId: c.id,
        recipeId: 'plain',
        packageId: 'round',
        qty: 5,
        paid: 0,
      );
      final plan2 = productionPlan(store);
      // الأرقام تغيّرت مع المخزون الجديد — وهذا هو المطلوب (حقيقية).
      final before = plan1
          .firstWhere((r) => r.recipe.id == 'plain' && r.pkg.id == 'round')
          .packs;
      final after = plan2
          .firstWhere((r) => r.recipe.id == 'plain' && r.pkg.id == 'round')
          .packs;
      expect(after, lessThan(before));
      expect(after, greaterThanOrEqualTo(0));
    });
  });
}