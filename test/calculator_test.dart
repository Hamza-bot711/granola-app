// اختبارات الحاسبة — تطابق granola-pricing.md بالقرش.
import 'package:flutter_test/flutter_test.dart';
import 'package:granola_app/calculator.dart';
import 'package:granola_app/models.dart';

void main() {
  final recipes = defaultRecipes();
  Recipe byId(String id) => recipes.firstWhere((r) => r.id == id);

  test('سادة: سعر الجرام 14.77', () {
    final c = calculateBatch(recipe: byId('plain'), oatsGrams: 50);
    expect(c.totalCost, closeTo(2954, 1));
    expect(c.pricePerGram, closeTo(14.77, 0.01));
  });

  test('زبيب + دبس: سعر الجرام 14.74', () {
    final c = calculateBatch(recipe: byId('raisin'), oatsGrams: 50);
    expect(c.totalCost, closeTo(4422, 2));
    expect(c.pricePerGram, closeTo(14.74, 0.01));
  });

  test('شوكولاتة وسط: سعر الجرام 15.76', () {
    final c = calculateBatch(recipe: byId('chocolate'), oatsGrams: 50);
    expect(c.pricePerGram, closeTo(15.76, 0.01));
  });

  test('فواكه مجففة: سعر الجرام 17.27', () {
    final c = calculateBatch(recipe: byId('fruits'), oatsGrams: 50);
    expect(c.pricePerGram, closeTo(17.27, 0.01));
  });

  test('شوفان 50 → 51: زيادة بنفس النسبة وليست متساوية', () {
    final c = calculateBatch(recipe: byId('plain'), oatsGrams: 51);
    expect(c.factor, closeTo(1.02, 0.001));
    expect(c.grams['pumpkin'], closeTo(30.6, 0.01));
    expect(c.grams['sunflower'], closeTo(25.5, 0.01));
    expect(c.grams['white_sesame'], closeTo(20.4, 0.01));
    expect(c.grams['black_sesame'], closeTo(15.3, 0.01));
    expect(c.grams['oil'], closeTo(30.6, 0.01));
    expect(c.finalWeight, closeTo(204, 0.01));
    // سعر الجرام لا يتغير مع التكبير (كل شيء يتناسب)
    expect(c.pricePerGram, closeTo(14.77, 0.01));
  });

  test('نقصان الشوفان إلى 25: الأساس 100غ', () {
    final c = calculateBatch(recipe: byId('plain'), oatsGrams: 25);
    expect(c.factor, closeTo(0.5, 0.001));
    expect(c.finalWeight, closeTo(100, 0.01));
    expect(c.totalCost, closeTo(1477, 1));
  });

  test('تكلفة عبوة دائرية سادة 2138 وربحها موجب', () {
    final c = calculateBatch(recipe: byId('plain'), oatsGrams: 50);
    final pkg = defaultPackages().firstWhere((p) => p.id == 'round');
    expect(packCost(c.pricePerGram, pkg), closeTo(2138, 2));
    expect(
      netProfitPerPack(
        pricePerGram: c.pricePerGram,
        pkg: pkg,
        settings: Settings(),
      ),
      greaterThan(2000),
    );
  });
}
