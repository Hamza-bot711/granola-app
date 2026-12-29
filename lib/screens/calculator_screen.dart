// الحاسبة — اختيار الصنف + كمية الدفعة (أي مكوّن أساس) + مكونات أساس
// قابلة للإخفاء بسهم + سعر بيع قابل للتعديل + ربح صافي
// (موكأب f2 المعتمد + تعديلات حمزة 2026-12-28).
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
  // المكوّن الأساسي الذي تُقاس به الكمية الآن (افتراضياً الشوفان).
  String driverId = 'oats';
  // مكونات الأساس مخفية افتراضياً — سهم للإظهار/الإخفاء.
  bool baseExpanded = false;

  late final TextEditingController oatsCtrl = TextEditingController(
    text: oats.toStringAsFixed(0),
  );
  // سعر البيع قابل للتعديل — يبدأ بسعر العبوة الافتراضي.
  late final TextEditingController sellPriceCtrl = TextEditingController(
    text: widget.store.packageById(packageId).sellPrice.toStringAsFixed(0),
  );

  void _setOats(double v) {
    setState(() {
      oats = v;
      oatsCtrl.text = v.toStringAsFixed(0);
    });
  }

  /// حفظ سعر البيع في المخزن (مصدر واحد للحقيقة في التطبيق كله).
  void _commitSellPrice() {
    final pkg = widget.store.packageById(packageId);
    final parsed = double.tryParse(sellPriceCtrl.text.trim());
    if (parsed != null && parsed > 0 && parsed != pkg.sellPrice) {
      widget.store.updatePackageSellPrice(pkg.id, parsed);
      setState(() {});
    }
  }

  @override
  void dispose() {
    oatsCtrl.dispose();
    sellPriceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.store.recipeById(recipeId);
    final drivers = driverOptions(recipe);
    // إن اختفى المحرِّك الحالي بعد تغيير الوصفة (أو تعديلها)، نعود للشوفان
    // حتى لا ينهار DropdownButton بقيمة غير موجودة في القائمة.
    final effectiveDriverId =
        drivers.any((d) => d.id == driverId) ? driverId : 'oats';
    // المكوّن المُحرِّك: الكمية التي يدخلها المستخدم تُقاس به.
    final driver = drivers.firstWhere(
      (b) => b.id == effectiveDriverId,
      orElse: () => drivers.first,
    );
    // مكافئ الشوفان: factor = الكمية / refGrams للمحرِّك، ثم نمرّر
    // (factor × 50) لـ calculateBatch ليبقى المنطق النقي كما هو.
    final equivalentOats =
        driver.refGrams > 0 ? (oats / driver.refGrams) * 50 : oats;
    final calc = calculateBatch(
      recipe: recipe,
      oatsGrams: equivalentOats,
      prices: widget.store.currentPrices,
    );
    final pkg = widget.store.packageById(packageId);
    final yields = batchYield(calc.finalWeight, widget.store.packages);
    final pack = packCost(calc.pricePerGram, pkg);
    // سعر البيع — القيمة المعدّلة يدوياً أو سعر العبوة الافتراضي.
    final sellPrice =
        double.tryParse(sellPriceCtrl.text.trim()) ?? pkg.sellPrice;
    final profit = sellPrice -
        pack -
        widget.store.settings.stickerCost -
        widget.store.settings.packagingExtra -
        widget.store.settings.deliveryPerOrder -
        widget.store.settings.electricityPerPack -
        widget.store.settings.labourAvg;

    // اختيارات جاهزة حسب المكوّن المختار (نسب من مرجعه).
    final presets = <double>[
      driver.refGrams,
      driver.refGrams * 2,
      driver.refGrams * 5,
      driver.refGrams * 10,
    ];
    final double sliderMax = (driver.refGrams * 10).clamp(500.0, 2000.0);

    // الأشرطة النسبية: تكاليف كل المكوّنات معاً لحساب النسب.
    final allCosts = <String, double>{
      for (final d in drivers) d.id: calc.costs[d.id] ?? 0,
    };
    final maxCost = allCosts.values.fold(0.0, (m, c) => c > m ? c : m);

    Widget costRow(String name, double grams, String unit, double cost) {
      final fraction = maxCost > 0 ? (cost / maxCost).clamp(0.0, 1.0) : 0.0;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '$name: ${fmt(grams, 1)} $unit',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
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
            const SizedBox(height: 4),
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
                  valueColor: const AlwaysStoppedAnimation(HabbaColors.gold),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // تنسيق حقل نص موحّد (محدَّد بحدود الهوية).
    InputDecoration fieldDeco({String? label, String? hint}) =>
        InputDecoration(
          labelText: label,
          helperText: hint,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: HabbaColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: HabbaColors.border),
          ),
        );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ملاحظة حمزة: يكفي عنوان «الحاسبة» — حُذف «الأساس 200غ
        // افتراضياً» والفقرة الوصفية تحته.
        sectionTitle('الحاسبة'),
        const SizedBox(height: 6),
        // ---- اختيار الصنف (الوصفة) — بطاقة بارزة في الأعلى ----
        HabbaWhiteCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  HugeIcon(
                    icon: HugeIcons.strokeRoundedCookingPot,
                    color: HabbaColors.gold,
                    size: 22,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'اختر الصنف الذي تريد حسابه',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButton<String>(
                value: widget.store.recipes
                            .where((r) => r.id == recipeId)
                            .length ==
                        1
                    ? recipeId
                    : (widget.store.recipes
                                .where((r) => r.id == recipe.id)
                                .length ==
                            1
                        ? recipe.id
                        : null),
                isExpanded: true,
                items: widget.store.recipes
                    .map(
                      (r) => DropdownMenuItem(
                        value: r.id,
                        child: Text(
                          r.name,
                          style: const TextStyle(fontFamily: 'Cairo'),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v == null) return;
                  final nextRecipe = widget.store.recipeById(v);
                  final nextDrivers = driverOptions(nextRecipe);
                  setState(() {
                    recipeId = v;
                    if (!nextDrivers.any((d) => d.id == driverId)) {
                      driverId = 'oats';
                      oats = baseIngredients.first.refGrams;
                      oatsCtrl.text = oats.toStringAsFixed(0);
                    }
                  });
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // ---- حجم الدفعة + اختيار المكوّن المُحرِّك ----
        HabbaWhiteCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'حجم الدفعة',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 10),
              DropdownButton<String>(
                value: drivers.where((d) => d.id == effectiveDriverId).length ==
                        1
                    ? effectiveDriverId
                    : null,
                isExpanded: true,
                items: drivers
                    .map(
                      (b) => DropdownMenuItem(
                        value: b.id,
                        child: Text(
                          '${b.name} — ${fmt(b.refGrams, 0)} ${b.unit}',
                          style: const TextStyle(fontFamily: 'Cairo'),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v == null) return;
                  final b = drivers.firstWhere(
                    (x) => x.id == v,
                    orElse: () => drivers.first,
                  );
                  setState(() {
                    driverId = v;
                    oats = b.refGrams; // أعد الكمية لمرجع المحرِّك (factor=1).
                    oatsCtrl.text = oats.toStringAsFixed(0);
                  });
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: oatsCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                decoration: fieldDeco(
                  label: driver.unit == 'مل'
                      ? 'إدخال مباشر — مل ${driver.name}'
                      : 'إدخال مباشر — جرامات ${driver.name}',
                  hint: driver.unit == 'مل'
                      ? 'اكتب أي كمية بالمل وتُحسب كل المكونات فوراً'
                      : 'اكتب أي كمية بالجرام وتُحسب كل المكونات فوراً',
                ),
                onChanged: (v) {
                  final parsed = double.tryParse(v.trim());
                  if (parsed != null && parsed > 0) {
                    setState(() => oats = parsed);
                  }
                },
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: presets.map((g) {
                  final sel = oats == g;
                  return ChoiceChip(
                    label: Text(
                      '${g.toStringAsFixed(0)} ${driver.unit}',
                      style: const TextStyle(fontFamily: 'Cairo'),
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
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${oats.toStringAsFixed(0)} ${driver.unit} ${driver.name}',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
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
                value: oats.clamp(10.0, sliderMax),
                min: 10,
                max: sliderMax,
                divisions: (sliderMax - 10).round(),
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
            ],
          ),
        ),
        const SizedBox(height: 14),
        // ---- الوزن النهائي والعائد — ظاهر دائماً ----
        HabbaWhiteCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'الوزن النهائي والعائد',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              infoRow('الوزن النهائي', '${fmt(calc.finalWeight, 1)} غ'),
              ...widget.store.packages.map((p) {
                final count = yields[p] ?? 0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text(
                    '${p.name} (${fmt(p.capacityGrams, 0)}غ): $count عبوة',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: HabbaColors.green,
                    ),
                  ),
                );
              }),
              const Divider(height: 16),
              ...drivers.map((d) {
                final grams = calc.grams[d.id] ?? 0;
                final cost = calc.costs[d.id] ?? 0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    '${d.name}: ${fmt(grams, 1)} ${d.unit} — ${fmtInt(cost)} ريال',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: HabbaColors.ink,
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // ---- مكونات الأساس — قابلة للإخفاء بسهم ----
        HabbaWhiteCard(
          child: Column(
            children: [
              InkWell(
                onTap: () => setState(() => baseExpanded = !baseExpanded),
                borderRadius: BorderRadius.circular(12),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'مكونات الأساس — تفصيل التكلفة',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: baseExpanded ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeInOut,
                      child: const Icon(
                        Icons.keyboard_arrow_down,
                        color: HabbaColors.green,
                        size: 26,
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeInOut,
                alignment: Alignment.topCenter,
                child: baseExpanded
                    ? Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Column(
                          children: [
                            ...drivers.asMap().entries.map((e) {
                              final d = e.value;
                              return costRow(
                                d.name,
                                calc.grams[d.id] ?? 0,
                                d.unit,
                                calc.costs[d.id] ?? 0,
                              ).stagger(e.key);
                            }),
                            const Divider(height: 18),
                            infoRow('تكلفة الأساس + الزيت', '${fmtInt(calc.baseCost)} ريال'),
                            infoRow('تكلفة النكهة', '${fmtInt(calc.flavourCost)} ريال'),
                            infoRow('التكلفة الكلية', '${fmtInt(calc.totalCost)} ريال'),
                            infoRow('الوزن النهائي', '${fmt(calc.finalWeight, 1)} غ'),
                            infoRow('سعر الجرام', '${fmt(calc.pricePerGram)} ريال'),
                          ],
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // ---- العبوة والربح ----
        sectionTitle('العبوة والربح'),
        DropdownButton<String>(
          value: widget.store.packages.where((p) => p.id == packageId).length ==
                  1
              ? packageId
              : (widget.store.packages.where((p) => p.id == pkg.id).length == 1
                  ? pkg.id
                  : null),
          isExpanded: true,
          items: widget.store.packages
              .map(
                (p) => DropdownMenuItem(
                  value: p.id,
                  child: Text(
                    '${p.name} — ${fmt(p.capacityGrams, 0)}غ',
                    style: const TextStyle(fontFamily: 'Cairo'),
                  ),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v == null) return;
            final p = widget.store.packageById(v);
            setState(() {
              packageId = v;
              sellPriceCtrl.text = p.sellPrice.toStringAsFixed(0);
            });
          },
        ),
        const SizedBox(height: 10),
        infoRow('تكلفة العبوة (مكونات + عبوة)', '${fmtInt(pack)} ريال'),
        // سعر البيع — قابل للتعديل ويُحفظ في المخزن.
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'سعر البيع (قابل للتعديل)',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 120,
                    child: TextField(
                      controller: sellPriceCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: fmtInt(pkg.sellPrice),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: HabbaColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: HabbaColors.border),
                        ),
                      ),
                      onChanged: (_) => setState(() {}),
                      onEditingComplete: () {
                        _commitSellPrice();
                        FocusScope.of(context).unfocus();
                      },
                      onSubmitted: (_) => _commitSellPrice(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'ريال',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'يُحفظ سعر العبوة في كل التطبيق (الطلبات والحاسبة)',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: HabbaColors.muted,
                ),
              ),
            ],
          ),
        ),
        // بطاقة ربح صافي — داكنة بلون الهوية.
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
                      'سعر البيع ${fmtInt(sellPrice)} — التكلفة ${fmtInt(pack)}',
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
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'تنبيه: هذه العبوة تخسر بهذا السعر — راجع سعر البيع.',
              style: TextStyle(
                fontFamily: 'Cairo',
                color: Colors.red,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
          ),
      ],
    );
  }
}