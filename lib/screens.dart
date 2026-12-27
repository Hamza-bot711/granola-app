// شاشات التطبيق — حَبّة، عربي RTL، أرقام بالريال اليمني.
// التصميم: ألوان الهوية فقط (كريمي/أخضر داكن/ذهبي)، Cairo Bold،
// بطاقات زجاجية، أيقونات Hugeicons، حركات flutter_animate.
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lottie/lottie.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:shimmer/shimmer.dart';

import 'calculator.dart';
import 'forms.dart';
import 'models.dart';
import 'product_images.dart';
import 'store.dart';
import 'theme.dart';

const teal = HabbaColors.green;
const gold = HabbaColors.gold;

Widget sectionTitle(String t) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 10),
  child: Text(
    t,
    style: const TextStyle(
      fontFamily: 'Cairo',
      fontSize: 20,
      fontWeight: FontWeight.w900,
      color: HabbaColors.green,
    ),
  ),
);

Widget infoRow(String label, String value) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 3),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(
        label,
        style: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 15,
          fontWeight: FontWeight.w800,
        ),
      ),
      Text(
        value,
        style: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 15,
          fontWeight: FontWeight.w900,
          color: HabbaColors.green,
        ),
      ),
    ],
  ),
);

// ---------- الرئيسية ----------
// مختصرة عمداً: شعار + صورة + 4 أرقام + زر واحد. لا نصوص تفسيرية هنا.
class HomeScreen extends StatelessWidget {
  final AppStore store;
  final ValueChanged<int> onNavigate;
  const HomeScreen({super.key, required this.store, required this.onNavigate});
  @override
  Widget build(BuildContext context) {
    final rems = store.reminders();
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      children: [
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.asset(
              'assets/logo-habba-only.png',
              height: 84,
              width: 220,
              fit: BoxFit.contain,
              errorBuilder: (c, e, s) => const Text(
                'حَبّة',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: HabbaColors.green,
                ),
              ),
            ),
          ),
        ).animate().fadeIn(duration: 400.ms),
        const SizedBox(height: 4),
        const Text(
          'سناك صحي خالٍ من المضافات',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: HabbaColors.green,
          ),
        ),
        const SizedBox(height: 10),
        const HabbaHeroImage(),
        const SizedBox(height: 10),
        HabbaCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              infoRow('المبيعات', '${fmtInt(store.totalSales)} ريال'),
              infoRow('المدفوع', '${fmtInt(store.totalPaid)} ريال'),
              infoRow('الباقي', '${fmtInt(store.totalRemaining)} ريال'),
              infoRow('الربح الصافي', '${fmtInt(store.totalProfit)} ريال'),
            ],
          ),
        ).stagger(0),
        const SizedBox(height: 10),
        const Text(
          '4 نكهات + 4 كوكيز — 7,000 ريال',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: HabbaColors.green,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => onNavigate(5),
            icon: const HugeIcon(
              icon: HugeIcons.strokeRoundedShoppingBag01,
              color: HabbaColors.green,
              size: 22,
            ),
            label: const Text(
              'اطلب الآن',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
          ),
        ).pulseCta(),
        if (rems.isNotEmpty) ...[
          const SizedBox(height: 12),
          ...rems.asMap().entries.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: HabbaWhiteCard(
                child: ListTile(
                  dense: true,
                  leading: const HugeIcon(
                    icon: HugeIcons.strokeRoundedBellRing,
                    color: HabbaColors.gold,
                    size: 26,
                  ),
                  title: Text(
                    e.value,
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ).stagger(e.key),
          ),
        ],
        // الوصول للأقسام غير الموجودة في الشريط السفلي:
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            _moreChip(context, 'العبوات', 3),
            _moreChip(context, 'العملاء', 4),
            _moreChip(context, 'المخزون', 6),
            _moreChip(context, 'الإعدادات', 8),
          ],
        ),
      ],
    );
  }

  Widget _moreChip(BuildContext context, String label, int pageIndex) =>
      OutlinedButton(
        onPressed: () => onNavigate(pageIndex),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: HabbaColors.gold),
          foregroundColor: HabbaColors.green,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w900,
          ),
        ),
      );
}

// ---------- الحاسبة ----------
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
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionTitle('الحاسبة — الأساس 200غ افتراضياً'),
        const Text(
          'زيادة أو نقصان الشوفان بالجرام تزيد/تنقص كل المكونات بنفس النسبة، '
          'وليس جراماً متساوياً لكل مكون.',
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
            if (parsed != null && parsed > 0) setState(() => oats = parsed);
          },
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: _presets.map((g) {
            final sel = oats == g;
            return ChoiceChip(
              label: Text(
                '${g.toStringAsFixed(0)} غ',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w900,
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
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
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
        sectionTitle('مكونات الأساس'),
        ...baseIngredients.asMap().entries.map((e) {
          final b = e.value;
          final g = calc.grams[b.id] ?? 0;
          final c = calc.costs[b.id] ?? 0;
          return infoRow(
            '${b.name}: ${fmt(g, 1)} غ',
            '${fmtInt(c)} ريال',
          ).stagger(e.key);
        }),
        infoRow(
          'زيت جوز هند: ${fmt(calc.grams['oil'] ?? 0, 1)} مل',
          '${fmtInt(calc.costs['oil'] ?? 0)} ريال',
        ),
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
        infoRow('الربح الصافي للعبوة', '${fmtInt(profit)} ريال'),
        if (profit < 0)
          const Text(
            'تنبيه: هذه العبوة تخسر بهذا السعر — راجع سعر البيع.',
            style: TextStyle(
              fontFamily: 'Cairo',
              color: Colors.red,
              fontWeight: FontWeight.w900,
            ),
          ),
      ],
    );
  }
}

// ---------- الوصفات ----------
class RecipesScreen extends StatefulWidget {
  final AppStore store;
  const RecipesScreen({super.key, required this.store});
  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionTitle('الوصفات — سعر الجرام من فواتير اليوم'),
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: CachedNetworkImage(
            imageUrl: 'https://images.unsplash.com/photo-1517093157656-b9eccef91cb1?w=800&q=80',
            height: 150,
            width: double.infinity,
            fit: BoxFit.cover,
            placeholder: (c, u) => Shimmer.fromColors(
              baseColor: HabbaColors.border,
              highlightColor: HabbaColors.creamCard,
              child: Container(height: 150, color: HabbaColors.creamCard),
            ),
            errorWidget: (c, u, e) => Image.asset(
              'assets/hero-packs.jpg',
              height: 150,
              fit: BoxFit.cover,
            ),
          ),
        ).animate().fadeIn(duration: 500.ms),
        const SizedBox(height: 8),
        const Text(
          'إذا تغيّر سعر أي صنف في الفواتير، تتغير كل الحسابات والعروض تلقائياً.',
          style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w800),
        ),
        ...widget.store.recipes.toList().asMap().entries.map((e) {
          final r = e.value;
          final calc = calculateBatch(
            recipe: r,
            oatsGrams: 50,
            prices: widget.store.currentPrices,
          );
          final imgKey = ProductImageStore.recipeKey(r.id);
          final imgStore = ProductImageStore.instance;
          return AnimatedBuilder(
            animation: imgStore,
            builder: (context, _) => HabbaWhiteCard(
              child: ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 52,
                    height: 52,
                    child: imgStore.imageFor(
                      imgKey,
                      Container(
                        color: HabbaColors.cream,
                        alignment: Alignment.center,
                        child: const HugeIcon(
                          icon: HugeIcons.strokeRoundedCookingPot,
                          color: HabbaColors.gold,
                          size: 30,
                        ),
                      ),
                      width: 52,
                      height: 52,
                    ),
                  ),
                ),
                title: Text(
                  r.name,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w900,
                  ),
                ),
                subtitle: Text(
                  r.isPlaceholder
                      ? 'قيد التحديد — الكمية والسعر لم يحددا بعد'
                      : 'سعر الجرام: ${fmt(calc.pricePerGram)} ريال — الوزن: ${fmt(calc.finalWeight, 0)}غ',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w800,
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'تعديل الوصفة',
                      onPressed: () =>
                          showRecipeEditor(context, widget.store, existing: r),
                      icon: const HugeIcon(
                        icon: HugeIcons.strokeRoundedPencilEdit02,
                        color: HabbaColors.green,
                        size: 24,
                      ),
                    ),
                    IconButton(
                      tooltip: 'تغيير صورة المنتج',
                      onPressed: () async {
                        final ok = await imgStore.pickAndSave(imgKey);
                        if (!ok && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'لم يتم تغيير الصورة',
                                style: TextStyle(fontFamily: 'Cairo'),
                              ),
                            ),
                          );
                        }
                      },
                      icon: const HugeIcon(
                        icon: HugeIcons.strokeRoundedCamera01,
                        color: HabbaColors.gold,
                        size: 24,
                      ),
                    ),
                    Text(
                      '${fmtInt(calc.totalCost)} ريال',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w900,
                        color: HabbaColors.green,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ).stagger(e.key);
        }),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: () => showRecipeEditor(context, widget.store),
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedAddCircle,
            color: HabbaColors.green,
            size: 22,
          ),
          label: const Text('إضافة وصفة جديدة'),
        ),
      ],
    );
  }
}

// ---------- العبوات ----------
class PackagesScreen extends StatefulWidget {
  final AppStore store;
  const PackagesScreen({super.key, required this.store});
  @override
  State<PackagesScreen> createState() => _PackagesScreenState();
}

class _PackagesScreenState extends State<PackagesScreen> {
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionTitle('العبوات'),
        ...widget.store.packages.map(
          (p) => HabbaWhiteCard(
            child: ListTile(
              title: Text(p.name),
              subtitle: Text(
                'السعة ${fmt(p.capacityGrams, 0)}غ — سعر العبوة ${fmtInt(p.packagePrice)} ريال',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('بيع: ${fmtInt(p.sellPrice)} ريال'),
                  IconButton(
                    tooltip: 'تعديل العبوة',
                    onPressed: () =>
                        showPackageEditor(context, widget.store, existing: p),
                    icon: const HugeIcon(
                      icon: HugeIcons.strokeRoundedPencilEdit02,
                      color: HabbaColors.green,
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: () => showPackageEditor(context, widget.store),
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedAddCircle,
            color: HabbaColors.green,
            size: 22,
          ),
          label: const Text('إضافة عبوة جديدة'),
        ),
      ],
    );
  }
}

// ---------- العملاء ----------
class CustomersScreen extends StatefulWidget {
  final AppStore store;
  const CustomersScreen({super.key, required this.store});
  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _loc = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _loc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionTitle('إضافة عميل'),
        TextField(
          controller: _name,
          decoration: const InputDecoration(labelText: 'اسم العميل'),
        ),
        TextField(
          controller: _phone,
          decoration: const InputDecoration(labelText: 'الهاتف'),
          keyboardType: TextInputType.phone,
        ),
        TextField(
          controller: _loc,
          decoration: const InputDecoration(labelText: 'الموقع'),
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: _name.text.isEmpty
              ? null
              : () {
                  setState(() {
                    widget.store.addCustomer(
                      _name.text,
                      _phone.text,
                      _loc.text,
                    );
                    _name.clear();
                    _phone.clear();
                    _loc.clear();
                  });
                },
          child: const Text('حفظ العميل'),
        ),
        sectionTitle('سجل العملاء'),
        if (widget.store.customers.isEmpty)
          const Text('لا يوجد عملاء بعد — أضف أول عميل.')
        else
          ...widget.store.customers.map((c) {
            final due = widget.store.orders
                .where((o) => o.customerId == c.id)
                .fold(0.0, (s, o) => s + o.remaining);
            return HabbaWhiteCard(
              child: ListTile(
                title: Text(
                  c.name,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w900,
                  ),
                ),
                subtitle: Text(
                  '${c.phone} — ${c.location}\nالباقي عليه: ${fmtInt(due)} ريال',
                ),
                isThreeLine: true,
              ),
            );
          }),
      ],
    );
  }
}

// ---------- الطلبات ----------
class OrdersScreen extends StatefulWidget {
  final AppStore store;
  const OrdersScreen({super.key, required this.store});
  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  /// شريحة الحالة الدلالية: جديد=ذهبي، جاهز=أخضر، تم التوصيل=باهت،
  /// متأخر=أحمر (توكنز في theme.dart).
  Widget _statusPill(OrderItem o) {
    final late = orderIsLate(o);
    final color = HabbaStatusTokens.statusColor(o.status, isLate: late);
    final label = late && o.status != OrderStatus.delivered
        ? 'متأخر'
        : o.status.label;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Cairo',
          fontWeight: FontWeight.w900,
          fontSize: 13,
          color: color,
        ),
      ),
    );
  }

  Widget _orderCard(OrderItem o) {
    final c = widget.store.customerById(o.customerId);
    return HabbaWhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              '${c?.name ?? 'عميل'} — ${widget.store.recipeById(o.recipeId).name}',
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontWeight: FontWeight.w900,
              ),
            ),
            subtitle: Text(
              '${widget.store.packageById(o.packageId).name} × ${o.qty} — '
              'بيع ${fmtInt(o.sellTotal)} — مدفوع ${fmtInt(o.paid)} — '
              'باقي ${fmtInt(o.remaining)}',
            ),
            trailing: _statusPill(o),
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => showPaymentSheet(context, widget.store, o),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: HabbaColors.gold),
                    foregroundColor: HabbaColors.green,
                  ),
                  icon: const HugeIcon(
                    icon: HugeIcons.strokeRoundedWallet01,
                    color: HabbaColors.gold,
                    size: 20,
                  ),
                  label: const Text(
                    'تسجيل دفعة',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (o.status == OrderStatus.newOrder)
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        widget.store.setOrderStatus(o, OrderStatus.ready),
                    icon: const HugeIcon(
                      icon: HugeIcons.strokeRoundedCheckmarkCircle01,
                      color: HabbaColors.green,
                      size: 20,
                    ),
                    label: const Text(
                      'تحديد كجاهز',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                )
              else if (o.status == OrderStatus.ready)
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        widget.store.setOrderStatus(o, OrderStatus.delivered),
                    icon: const HugeIcon(
                      icon: HugeIcons.strokeRoundedDeliveryTruck01,
                      color: HabbaColors.green,
                      size: 20,
                    ),
                    label: const Text(
                      'تم التوصيل',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionTitle('الطلبات'),
        if (widget.store.customers.isEmpty)
          const Text('أضف عميلاً أولاً من شاشة العملاء، ثم سجّل طلبه هنا.')
        else if (widget.store.orders.isEmpty)
          const Text('لا توجد طلبات بعد.')
        else
          ...widget.store.orders.map(_orderCard),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: widget.store.customers.isEmpty
              ? null
              : () => showOrderForm(context, widget.store),
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedShoppingBag01,
            color: HabbaColors.green,
            size: 22,
          ),
          label: const Text('تسجيل طلب جديد'),
        ),
        const SizedBox(height: 8),
        const Text(
          'الأوردرات من واتساب: حوّل رسالة الأوردر إلى Muse في واتساب، '
          'وهو يقيّدها ويرفعها إلى Appwrite، والتطبيق ينزّلها بالمزامنة.',
          style: TextStyle(color: Colors.grey),
        ),
      ],
    );
  }
}

// ---------- المخزون والفواتير ----------
class InventoryScreen extends StatefulWidget {
  final AppStore store;
  const InventoryScreen({super.key, required this.store});
  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  @override
  Widget build(BuildContext context) {
    final low = widget.store.lowStock;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionTitle('المخزون'),
        if (low.isNotEmpty)
          HabbaWhiteCard(
            child: Row(
              children: [
                const HugeIcon(
                  icon: HugeIcons.strokeRoundedAlertCircle,
                  color: Colors.red,
                  size: 28,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'تنبيه — تحت الحد الأدنى: '
                    '${low.map((i) => '${i.name} (${fmt(i.stock, 0)} ${i.unit})').join('، ')}',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w900,
                      color: Colors.red,
                    ),
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 300.ms),
        ...widget.store.ingredients.map(
          (i) => HabbaWhiteCard(
            child: ListTile(
              title: Text(
                i.name,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w900,
                ),
              ),
              subtitle: Text(
                'سعر الجرام: ${fmt(i.pricePerGram)} ريال — المخزون: ${fmt(i.stock, 0)} ${i.unit}',
              ),
              trailing: i.stock <= i.minStock
                  ? const HugeIcon(
                      icon: HugeIcons.strokeRoundedAlertCircle,
                      color: Colors.red,
                      size: 28,
                    )
                  : null,
            ),
          ),
        ),
        sectionTitle('الفواتير'),
        if (widget.store.invoices.isEmpty)
          const Text(
            'لا توجد فواتير بعد. عند إدخال فاتورة جديدة يتحدث سعر الجرام '
            'وتتغير كل الحسابات والعروض تلقائياً.',
          )
        else
          ...widget.store.invoices.map(
            (inv) => ListTile(
              title: Text(
                '${widget.store.ingredients.firstWhere((i) => i.id == inv.ingredientId, orElse: () => widget.store.ingredients.first).name} — ${fmtInt(inv.totalPrice)} ريال',
              ),
              subtitle: Text(
                'الكمية ${fmt(inv.qty, 0)} — ${inv.date.toIso8601String().substring(0, 10)}',
              ),
            ),
          ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: () => showInvoiceForm(context, widget.store),
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedAddCircle,
            color: HabbaColors.green,
            size: 22,
          ),
          label: const Text('فاتورة جديدة'),
        ),
      ],
    );
  }
}

// ---------- التقارير ----------
class ReportsScreen extends StatelessWidget {
  final AppStore store;
  const ReportsScreen({super.key, required this.store});
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionTitle('التقارير — الرصيد والربح'),
        infoRow('إجمالي المبيعات', '${fmtInt(store.totalSales)} ريال'),
        infoRow('المدفوع', '${fmtInt(store.totalPaid)} ريال'),
        infoRow('الباقي على العملاء', '${fmtInt(store.totalRemaining)} ريال'),
        infoRow('الربح الصافي التقديري', '${fmtInt(store.totalProfit)} ريال'),
        infoRow('عدد الطلبات', '${store.orders.length}'),
        infoRow('عدد العملاء', '${store.customers.length}'),
        const SizedBox(height: 12),
        sectionTitle('تصدير'),
        ElevatedButton(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: store.exportOrdersCsv()));
            showDialog(
              context: context,
              builder: (c) => AlertDialog(
                backgroundColor: HabbaColors.creamCard,
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Lottie.asset(
                      'assets/lottie/success.json',
                      width: 140,
                      height: 140,
                      repeat: false,
                    ),
                    const Text(
                      'تم نسخ تقرير CSV — الصقه في Excel',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
          child: const Text('نسخ تقرير CSV (لـ Excel)'),
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: store.exportReportText()));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('تم نسخ التقرير النصي — جاهز للطباعة/PDF'),
              ),
            );
          },
          child: const Text('نسخ التقرير النصي (للطباعة / PDF)'),
        ),
        const SizedBox(height: 8),
        const Text(
          'تصدير PDF/Excel كملفات مباشرة يُفعَّل مع حزمة pdf في المرحلة التالية؛ '
          'النسخ أعلاه يعطي نفس البيانات الآن.',
          style: TextStyle(color: Colors.grey),
        ),
      ],
    );
  }
}

// ---------- الإعدادات ----------
class SettingsScreen extends StatefulWidget {
  final AppStore store;
  const SettingsScreen({super.key, required this.store});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final Map<String, TextEditingController> _ctrls = {
    'sticker': TextEditingController(
      text: widget.store.settings.stickerCost.toStringAsFixed(2),
    ),
    'packaging': TextEditingController(
      text: widget.store.settings.packagingExtra.toStringAsFixed(0),
    ),
    'delivery': TextEditingController(
      text: widget.store.settings.deliveryPerOrder.toStringAsFixed(0),
    ),
    'electricity': TextEditingController(
      text: widget.store.settings.electricityPerPack.toStringAsFixed(1),
    ),
    'labour': TextEditingController(
      text: widget.store.settings.labourAvg.toStringAsFixed(0),
    ),
  };

  @override
  void dispose() {
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  double _val(String key, double fallback) =>
      double.tryParse(_ctrls[key]!.text.trim().replaceAll(',', '')) ?? fallback;

  @override
  Widget build(BuildContext context) {
    final s = widget.store.settings;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionTitle('الإعدادات — التكاليف الإضافية'),
        const Text(
          'القيم قابلة للتعديل — تُحفظ محلياً وتنعكس على كل '
          'الحسابات والتقارير فوراً.',
        ),
        const SizedBox(height: 8),
        ...[
          ('sticker', 'لواصق للعبوة', 'sticker'),
          ('packaging', 'تغليف إضافي للعبوة', 'packaging'),
          ('delivery', 'توصيل للطلب', 'delivery'),
          ('electricity', 'كهرباء للعبوة', 'electricity'),
          ('labour', 'متوسط الأتعاب للعبوة', 'labour'),
        ].map(
          (e) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextField(
              controller: _ctrls[e.$1]!,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: InputDecoration(
                labelText: e.$2,
                helperText: 'الحالي: ${_currentLabel(e.$3)}',
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        ElevatedButton.icon(
          onPressed: () {
            setState(() {
              s.stickerCost = _val('sticker', s.stickerCost);
              s.packagingExtra = _val('packaging', s.packagingExtra);
              s.deliveryPerOrder = _val('delivery', s.deliveryPerOrder);
              s.electricityPerPack = _val('electricity', s.electricityPerPack);
              s.labourAvg = _val('labour', s.labourAvg);
            });
            widget.store.save();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'تم حفظ الإعدادات',
                  style: TextStyle(fontFamily: 'Cairo'),
                ),
              ),
            );
          },
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedCheckmarkCircle01,
            color: HabbaColors.green,
            size: 22,
          ),
          label: const Text('حفظ الإعدادات'),
        ),
        const SizedBox(height: 12),
        const Text(
          'ملاحظة: عند تغيّر أسعار الأصناف في الفواتير، تتغير كل الحسابات، '
          'وبالتالي يجب مراجعة العروض وأسعار البيع.',
        ),
      ],
    );
  }

  String _currentLabel(String key) {
    final s = widget.store.settings;
    switch (key) {
      case 'sticker':
        return '${fmt(s.stickerCost)} ريال';
      case 'packaging':
        return '${fmt(s.packagingExtra, 0)} ريال';
      case 'delivery':
        return '${fmt(s.deliveryPerOrder, 0)} ريال';
      case 'electricity':
        return '${fmt(s.electricityPerPack, 1)} ريال';
      case 'labour':
        return s.labourAvg == 0 ? 'لم يحدد بعد' : '${fmtInt(s.labourAvg)} ريال';
      default:
        return '';
    }
  }
}
