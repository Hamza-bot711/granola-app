// الحاسبة — إدخال مباشر + اختيارات جاهزة + تفصيل تكلفة كل مكوّن
// بصري (أشرطة نسبية) + بطاقة ربح صافي (موكأب f2 المعتمد).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';

import '../calculator.dart';
import '../store.dart';
import '../theme.dart';
import 'common.dart';

class CalculatorScreen extends StatefulWidget {
  final AppStore store;
  const CalculatorScreen({super.key, required this.store});
  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  double oats = 50;
  String recipeId = 'plain';
  String packageId = 'round';
  late final TextEditingController oatsCtrl = TextEditingController(
    text: oats.toStringAsFixed(0),
  );

  static const _presets = [50.0, 100.0, 250.0, 500.0];

  void _setOats(double v) {
    setState(() {
      oats = v;
      oatsCtrl.text = v.toStringAsFixed(0);
    });
  }

  @override
  void dispose() {
    oatsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.store.recipeById(recipeId);
    final calc = calculateBatch(
      recipe: recipe,
      oatsGrams: oats,
      prices: widget.store.currentPrices,
    );
    final pkg = widget.store.packageById(packageId);
    final pack = packCost(calc.pricePerGram, pkg);
    final profit = netProfitPerPack(
      pricePerGram: calc.pricePerGram,
      pkg: pkg,
      settings: widget.store.settings,
    );

    // الأشرطة النسبية: أعرض تكاليف كل المكوّنات معاً لحساب النسب.
    final allCosts = <String, double>{
      for (final b in baseIngredients) b.id: calc.costs[b.id] ?? 0,
      'oil': calc.costs['oil'] ?? 0,
    };
    final maxCost = allCosts.values.fold(
      0.0,
      (m, c) => c > m ? c : m,
    );

    Widget costRow(String name, double grams, String unit, double cost) {
      final fraction = maxCost > 0 ? (cost / maxCost).clamp(0.0, 1.0) : 0.0;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$name: ${fmt(grams, 1)} $unit',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    fontWeight: FontWeight.w600, // نص جسم
                  ),
                ),
                Text(
                  '${fmtInt(cost)} ريال',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: HabbaColors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            // الشريط النسبي — تكلفة المكوّن مقارنةً بالأغلى.
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: fraction),
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOut,
                builder: (context, v, _) => LinearProgressIndicator(
                  value: v,
                  minHeight: 7,
                  backgroundColor: HabbaColors.border,
                  valueColor: const AlwaysStoppedAnimation(
                    HabbaColors.gold,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionTitle('الحاسبة — الأساس 200غ افتراضياً'),
        const Text(
          'زيادة أو نقصان الشوفان بالجرام تزيد/تنقص كل المكونات بنفس النسبة، '
          'وليس جراماً متساوياً لكل مكون.',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w600,
            color: HabbaColors.muted,
          ),
        ),
        TextField(
          controller: oatsCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          ],
          decoration: const InputDecoration(
            labelText: 'إدخال مباشر — جرامات الشوفان',
            helperText: 'اكتب أي كمية بالجرام وتُحسب كل المكونات فوراً',
          ),
          onChanged: (v) {
            final parsed = double.tryParse(v.trim());
            if (parsed != null && parsed > 0) {
              setState(() => oats = parsed);
            }
          },
        ),
        const SizedBox(height: 10),
        // اختيارات جاهزة (موكأب f2).
        Wrap(
          spacing: 8,
          children: _presets.map((g) {
            final sel = oats == g;
            return ChoiceChip(
              label: Text(
                '${g.toStringAsFixed(0)} غ',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w700,
                ),
              ),
              selected: sel,
              selectedColor: HabbaColors.gold,
              onSelected: (_) => _setOats(g),
            );
          }).toList(),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: const HugeIcon(
                icon: HugeIcons.strokeRoundedMinusSignCircle,
                size: 38,
                color: HabbaColors.gold,
              ),
              onPressed: oats > 1 ? () => _setOats(oats - 1) : null,
            ),
            Text(
              '${oats.toStringAsFixed(0)} غ شوفان',
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            IconButton(
              icon: const HugeIcon(
                icon: HugeIcons.strokeRoundedPlusSignCircle,
                size: 38,
                color: HabbaColors.green,
              ),
              onPressed: () => _setOats(oats + 1),
            ),
          ],
        ),
        Slider(
          value: oats.clamp(10, 500),
          min: 10,
          max: 500,
          divisions: 490,
          label: oats.toStringAsFixed(0),
          onChanged: (v) => _setOats(v.roundToDouble()),
        ),
        Text(
          'عامل التكبير: ${fmt(calc.factor, 3)}',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w600,
            color: HabbaColors.muted,
          ),
        ),
        sectionTitle('الوصفة'),
        DropdownButton<String>(
          value: recipeId,
          isExpanded: true,
          items: widget.store.recipes
              .map(
                (r) => DropdownMenuItem(
                  value: r.id,
                  child: Text(
                    r.name + (r.isPlaceholder ? ' (قيد التحديد)' : ''),
                  ),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => recipeId = v!),
        ),
        sectionTitle('مكونات الأساس — تفصيل التكلفة'),
        ...baseIngredients.asMap().entries.map((e) {
          final b = e.value;
          return costRow(b.name, calc.grams[b.id] ?? 0, 'غ', calc.costs[b.id] ?? 0)
              .stagger(e.key);
        }),
        costRow('زيت جوز هند', calc.grams['oil'] ?? 0, 'مل', calc.costs['oil'] ?? 0),
        const Divider(),
        infoRow('تكلفة الأساس + الزيت', '${fmtInt(calc.baseCost)} ريال'),
        infoRow('تكلفة النكهة', '${fmtInt(calc.flavourCost)} ريال'),
        infoRow('التكلفة الكلية', '${fmtInt(calc.totalCost)} ريال'),
        infoRow('الوزن النهائي', '${fmt(calc.finalWeight, 1)} غ'),
        infoRow('سعر الجرام', '${fmt(calc.pricePerGram)} ريال'),
        sectionTitle('العبوة والربح'),
        DropdownButton<String>(
          value: packageId,
          isExpanded: true,
          items: widget.store.packages
              .map(
                (p) => DropdownMenuItem(
                  value: p.id,
                  child: Text('${p.name} — ${fmt(p.capacityGrams, 0)}غ'),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => packageId = v!),
        ),
        infoRow('تكلفة العبوة (مكونات + عبوة)', '${fmtInt(pack)} ريال'),
        infoRow('سعر البيع', '${fmtInt(pkg.sellPrice)} ريال'),
        // بطاقة ربح صافي (موكأب f2) — داكنة بلون الهوية.
        Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: HabbaColors.greenDark,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              const HugeIcon(
                icon: HugeIcons.strokeRoundedProfit,
                color: HabbaColors.gold,
                size: 34,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'الربح الصافي للعبوة',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white70,
                      ),
                    ),
                    Text(
                      '${fmtInt(profit)} ريال',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: HabbaColors.goldLight,
                      ),
                    ),
                    Text(
                      'سعر البيع ${fmtInt(pkg.sellPrice)} — التكلفة ${fmtInt(pack)}',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ).stagger(7),
        if (profit < 0)
          const Text(
            'تنبيه: هذه العبوة تخسر بهذا السعر — راجع سعر البيع.',
            style: TextStyle(
              fontFamily: 'Cairo',
              color: Colors.red,
              fontWeight: FontWeight.w700,
            ),
          ),
      ],
    );
  }
}