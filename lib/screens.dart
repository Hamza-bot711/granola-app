// شاشات التطبيق — حَبّة، عربي RTL، أرقام بالريال اليمني.
// التصميم: ألوان الهوية فقط (كريمي/أخضر داكن/ذهبي)، Cairo Bold،
 // بطاقات زجاجية، أيقونات Hugeicons، حركات flutter_animate.
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:getwidget/getwidget.dart';
import 'package:lottie/lottie.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:shimmer/shimmer.dart';
import 'calculator.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';

const teal = HabbaColors.green;
const gold = HabbaColors.gold;

Widget sectionTitle(String t) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Text(t,
          style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: HabbaColors.green)),
    );

Widget infoRow(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 15,
                  fontWeight: FontWeight.w800)),
          Text(value,
              style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: HabbaColors.green)),
        ],
      ),
    );

// ---------- الرئيسية ----------
class HomeScreen extends StatelessWidget {
  final AppStore store;
  final VoidCallback onNavigate;
  const HomeScreen({super.key, required this.store, required this.onNavigate});
  @override
  Widget build(BuildContext context) {
    final rems = store.reminders();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // شعار حَبّة + الوسم
        Center(
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset('assets/logo-habba-only.png',
                    height: 120, fit: BoxFit.contain),
              ),
              const Text('حَبّة — سناك صحي خالٍ من المضافات',
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: HabbaColors.green)),
            ],
          ),
        ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.92, 0.92)),
        const SizedBox(height: 12),
        const HabbaHeroImage(),
        const SizedBox(height: 12),
        HabbaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('ملخص اليوم',
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      color: HabbaColors.green,
                      fontSize: 22,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              Text('المبيعات: ${fmtInt(store.totalSales)} ريال',
                  style: const TextStyle(
                      fontFamily: 'Cairo', fontWeight: FontWeight.w800)),
              Text('المدفوع: ${fmtInt(store.totalPaid)} ريال',
                  style: const TextStyle(
                      fontFamily: 'Cairo', fontWeight: FontWeight.w800)),
              Text('الباقي على العملاء: ${fmtInt(store.totalRemaining)} ريال',
                  style: const TextStyle(
                      fontFamily: 'Cairo', fontWeight: FontWeight.w800)),
              Text('الربح الصافي التقديري: ${fmtInt(store.totalProfit)} ريال',
                  style: const TextStyle(
                      fontFamily: 'Cairo',
                      color: HabbaColors.gold,
                      fontSize: 17,
                      fontWeight: FontWeight.w900)),
              Text('الطلبات: ${store.orders.length} — العملاء: ${store.customers.length}',
                  style: const TextStyle(
                      fontFamily: 'Cairo', fontWeight: FontWeight.w800)),
            ],
          ),
        ).stagger(0),
        const SizedBox(height: 12),
        GFButton(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('عرض حَبّة: 4 نكهات + 4 كوكيز بـ 7,000 ريال',
                    style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w900))));
          },
          text: 'اطلب الآن — عرض 4 نكهات + 4 كوكيز بـ 7,000 ريال',
          icon: const HugeIcon(icon: HugeIcons.strokeRoundedShoppingBag01, color: HabbaColors.green),
          color: HabbaColors.gold,
          textColor: HabbaColors.green,
          shape: GFButtonShape.pills,
          size: GFSize.LARGE,
          fullWidthButton: true,
        ).pulseCta(),
        sectionTitle('تذكير وإشعارات'),
        if (rems.isEmpty)
          const Text('لا توجد تذكيرات حالياً.',
              style: TextStyle(
                  fontFamily: 'Cairo', fontWeight: FontWeight.w800))
        else
          ...rems.asMap().entries.map((e) => HabbaWhiteCard(
              child: ListTile(
                  leading: const HugeIcon(icon: HugeIcons.strokeRoundedBellRing,
                      color: HabbaColors.gold, size: 28),
                  title: Text(e.value,
                      style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.w800)))).stagger(e.key)),
        const SizedBox(height: 8),
        const Text(
            'ملاحظة: الإشعارات على الجوال تعمل داخل التطبيق (تذكير). '
            'إشعارات Appwrite الفورية تُفعَّل بعد ربط بيانات Appwrite الحقيقية.',
            style: TextStyle(color: Colors.grey)),
      ],
    );
  }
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

  @override
  Widget build(BuildContext context) {
    final recipe = widget.store.recipeById(recipeId);
    final calc = calculateBatch(
        recipe: recipe, oatsGrams: oats, prices: widget.store.currentPrices);
    final pkg = widget.store.packageById(packageId);
    final pack = packCost(calc.pricePerGram, pkg);
    final profit = netProfitPerPack(
        pricePerGram: calc.pricePerGram, pkg: pkg, settings: widget.store.settings);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionTitle('الحاسبة — الأساس 200غ افتراضياً'),
        const Text(
            'زيادة أو نقصان الشوفان بالجرام تزيد/تنقص كل المكونات بنفس النسبة، '
            'وليس جراماً متساوياً لكل مكون.'),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
                icon: const HugeIcon(icon: HugeIcons.strokeRoundedMinusSignCircle, size: 38, color: HabbaColors.gold),
                onPressed: oats > 1
                    ? () => setState(() => oats -= 1)
                    : null),
            Text('${oats.toStringAsFixed(0)} غ شوفان',
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            IconButton(
                icon: const HugeIcon(icon: HugeIcons.strokeRoundedPlusSignCircle, size: 38, color: HabbaColors.green),
                onPressed: () => setState(() => oats += 1)),
          ],
        ),
        Slider(
          value: oats,
          min: 10,
          max: 500,
          divisions: 490,
          label: oats.toStringAsFixed(0),
          onChanged: (v) => setState(() => oats = v.roundToDouble()),
        ),
        Text('عامل التكبير: ${fmt(calc.factor, 3)}',
            textAlign: TextAlign.center),
        sectionTitle('الوصفة'),
        DropdownButton<String>(
          value: recipeId,
          isExpanded: true,
          items: widget.store.recipes
              .map((r) => DropdownMenuItem(
                  value: r.id,
                  child: Text(r.name + (r.isPlaceholder ? ' (قيد التحديد)' : ''))))
              .toList(),
          onChanged: (v) => setState(() => recipeId = v!),
        ),
        sectionTitle('مكونات الأساس'),
        ...baseIngredients.asMap().entries.map((e) {
          final b = e.value;
          final g = calc.grams[b.id] ?? 0;
          final c = calc.costs[b.id] ?? 0;
          return infoRow('${b.name}: ${fmt(g, 1)} غ', '${fmtInt(c)} ريال')
              .stagger(e.key);
        }),
        infoRow('زيت جوز هند: ${fmt(calc.grams['oil'] ?? 0, 1)} مل',
            '${fmtInt(calc.costs['oil'] ?? 0)} ريال'),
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
              .map((p) => DropdownMenuItem(
                  value: p.id,
                  child: Text('${p.name} — ${fmt(p.capacityGrams, 0)}غ')))
              .toList(),
          onChanged: (v) => setState(() => packageId = v!),
        ),
        infoRow('تكلفة العبوة (مكونات + عبوة)',
            '${fmtInt(pack)} ريال'),
        infoRow('سعر البيع', '${fmtInt(pkg.sellPrice)} ريال'),
        infoRow('الربح الصافي للعبوة', '${fmtInt(profit)} ريال'),
        if (profit < 0)
          const Text('تنبيه: هذه العبوة تخسر بهذا السعر — راجع سعر البيع.',
              style: TextStyle(
                  fontFamily: 'Cairo',
                  color: Colors.red,
                  fontWeight: FontWeight.w900)),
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
            imageUrl:
                'https://images.unsplash.com/photo-1517093157656-b9eccef91cb1?w=800&q=80',
            height: 150,
            width: double.infinity,
            fit: BoxFit.cover,
            placeholder: (c, u) => Shimmer.fromColors(
              baseColor: HabbaColors.border,
              highlightColor: HabbaColors.creamCard,
              child: Container(height: 150, color: HabbaColors.creamCard),
            ),
            errorWidget: (c, u, e) =>
                Image.asset('assets/hero-packs.jpg', height: 150, fit: BoxFit.cover),
          ),
        ).animate().fadeIn(duration: 500.ms),
        const SizedBox(height: 8),
        const Text(
            'إذا تغيّر سعر أي صنف في الفواتير، تتغير كل الحسابات والعروض تلقائياً.',
            style: TextStyle(
                fontFamily: 'Cairo', fontWeight: FontWeight.w800)),
        ...widget.store.recipes.toList().asMap().entries.map((e) {
          final r = e.value;
          final calc = calculateBatch(
              recipe: r, oatsGrams: 50, prices: widget.store.currentPrices);
          return HabbaWhiteCard(
            child: ListTile(
              leading: const HugeIcon(icon: HugeIcons.strokeRoundedCookingPot,
                  color: HabbaColors.gold, size: 30),
              title: Text(r.name,
                  style: const TextStyle(
                      fontFamily: 'Cairo', fontWeight: FontWeight.w900)),
              subtitle: Text(r.isPlaceholder
                  ? 'قيد التحديد — الكمية والسعر لم يحددا بعد'
                  : 'سعر الجرام: ${fmt(calc.pricePerGram)} ريال — الوزن: ${fmt(calc.finalWeight, 0)}غ',
                  style: const TextStyle(
                      fontFamily: 'Cairo', fontWeight: FontWeight.w800)),
              trailing: Text('${fmtInt(calc.totalCost)} ريال',
                  style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w900,
                      color: HabbaColors.green)),
            ),
          ).stagger(e.key);
        }),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: () {
            // إضافة وصفة سادة جديدة قابلة للتعديل لاحقاً
            setState(() {
              widget.store.recipes.add(Recipe(
                  id: 'custom${DateTime.now().millisecondsSinceEpoch}',
                  name: 'وصفة جديدة',
                  flavour: [],
                  finalWeightPer200gBase: 200));
            });
          },
          child: const Text('إضافة وصفة جديدة'),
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
        ...widget.store.packages.map((p) => HabbaWhiteCard(
              child: ListTile(
                title: Text(p.name),
                subtitle: Text(
                    'السعة ${fmt(p.capacityGrams, 0)}غ — سعر العبوة ${fmtInt(p.packagePrice)} ريال'),
                trailing: Text('بيع: ${fmtInt(p.sellPrice)} ريال'),
              ),
            )),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: () {
            setState(() {
              widget.store.packages.add(Package(
                  id: 'pkg${DateTime.now().millisecondsSinceEpoch}',
                  name: 'عبوة جديدة',
                  capacityGrams: 100,
                  packageWeightGrams: 0,
                  packagePrice: 0,
                  sellPrice: 5000));
            });
          },
          child: const Text('إضافة عبوة جديدة'),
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
            decoration: const InputDecoration(labelText: 'اسم العميل')),
        TextField(
            controller: _phone,
            decoration: const InputDecoration(labelText: 'الهاتف'),
            keyboardType: TextInputType.phone),
        TextField(
            controller: _loc,
            decoration: const InputDecoration(labelText: 'الموقع')),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: _name.text.isEmpty
              ? null
              : () {
                  setState(() {
                    widget.store.addCustomer(
                        _name.text, _phone.text, _loc.text);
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
                title: Text(c.name,
                    style: const TextStyle(
                        fontFamily: 'Cairo', fontWeight: FontWeight.w900)),
                subtitle: Text(
                    '${c.phone} — ${c.location}\nالباقي عليه: ${fmtInt(due)} ريال'),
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
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionTitle('الطلبات'),
        if (widget.store.customers.isEmpty)
          const Text(
              'أضف عميلاً أولاً من شاشة العملاء، ثم سجّل طلبه هنا.')
        else if (widget.store.orders.isEmpty)
          const Text('لا توجد طلبات بعد.')
        else
          ...widget.store.orders.map((o) {
            final c = widget.store.customerById(o.customerId);
            return HabbaWhiteCard(
              child: ListTile(
                title: Text(
                    '${c?.name ?? 'عميل'} — ${widget.store.recipeById(o.recipeId).name}',
                    style: const TextStyle(
                        fontFamily: 'Cairo', fontWeight: FontWeight.w900)),
                subtitle: Text(
                    '${widget.store.packageById(o.packageId).name} × ${o.qty} — '
                    'بيع ${fmtInt(o.sellTotal)} — مدفوع ${fmtInt(o.paid)} — '
                    'باقي ${fmtInt(o.remaining)} — ${o.status.label}'),
                trailing: IconButton(
                  icon: const HugeIcon(icon: HugeIcons.strokeRoundedCheckmarkCircle01,
                      color: HabbaColors.green, size: 28),
                  tooltip: 'تم التوصيل',
                  onPressed: () => setState(
                      () => o.status = OrderStatus.delivered),
                ),
              ),
            );
          }),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: widget.store.customers.isEmpty
              ? null
              : () {
                  setState(() {
                    widget.store.addOrder(
                      customerId: widget.store.customers.first.id,
                      recipeId: 'plain',
                      packageId: 'round',
                      qty: 1,
                      paid: 0,
                      source: 'manual',
                    );
                  });
                },
          child: const Text('تسجيل طلب سريع (سادة / دائرية / أول عميل)'),
        ),
        const SizedBox(height: 8),
        const Text(
            'الأوردرات من واتساب: حوّل رسالة الأوردر إلى Muse في واتساب، '
            'وهو يقيّدها ويرفعها إلى Appwrite، والتطبيق ينزّلها بالمزامنة.',
            style: TextStyle(color: Colors.grey)),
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
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionTitle('المخزون'),
        ...widget.store.ingredients.map((i) => HabbaWhiteCard(
              child: ListTile(
                title: Text(i.name,
                    style: const TextStyle(
                        fontFamily: 'Cairo', fontWeight: FontWeight.w900)),
                subtitle: Text(
                    'سعر الجرام: ${fmt(i.pricePerGram)} ريال — المخزون: ${fmt(i.stock, 0)} ${i.unit}'),
                trailing: i.stock <= i.minStock
                    ? const HugeIcon(icon: HugeIcons.strokeRoundedAlertCircle,
                        color: Colors.red, size: 28)
                    : null,
              ),
            )),
        sectionTitle('الفواتير'),
        if (widget.store.invoices.isEmpty)
          const Text(
              'لا توجد فواتير بعد. عند إدخال فاتورة جديدة يتحدث سعر الجرام '
              'وتتغير كل الحسابات والعروض تلقائياً.')
        else
          ...widget.store.invoices.map((inv) => ListTile(
                title: Text(
                    '${widget.store.ingredients.firstWhere((i) => i.id == inv.ingredientId, orElse: () => widget.store.ingredients.first).name} — ${fmtInt(inv.totalPrice)} ريال'),
                subtitle: Text(
                    'الكمية ${fmt(inv.qty, 0)} — ${inv.date.toIso8601String().substring(0, 10)}'),
              )),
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
            Clipboard.setData(
                ClipboardData(text: store.exportOrdersCsv()));
            showDialog(
              context: context,
              builder: (c) => AlertDialog(
                backgroundColor: HabbaColors.creamCard,
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Lottie.asset('assets/lottie/success.json',
                        width: 140, height: 140, repeat: false),
                    const Text('تم نسخ تقرير CSV — الصقه في Excel',
                        style: TextStyle(
                            fontFamily: 'Cairo',
                            fontWeight: FontWeight.w900)),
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
            Clipboard.setData(
                ClipboardData(text: store.exportReportText()));
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('تم نسخ التقرير النصي — جاهز للطباعة/PDF')));
          },
          child: const Text('نسخ التقرير النصي (للطباعة / PDF)'),
        ),
        const SizedBox(height: 8),
        const Text(
            'تصدير PDF/Excel كملفات مباشرة يُفعَّل مع حزمة pdf في المرحلة التالية؛ '
            'النسخ أعلاه يعطي نفس البيانات الآن.',
            style: TextStyle(color: Colors.grey)),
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
  @override
  Widget build(BuildContext context) {
    final s = widget.store.settings;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionTitle('الإعدادات — التكاليف الإضافية'),
        infoRow('لواصق للعبوة', '${fmt(s.stickerCost)} ريال'),
        infoRow('تغليف إضافي للعبوة', '${fmt(s.packagingExtra, 0)} ريال'),
        infoRow('توصيل للطلب', '${fmt(s.deliveryPerOrder, 0)} ريال'),
        infoRow('كهرباء للعبوة', '${fmt(s.electricityPerPack, 1)} ريال'),
        infoRow('متوسط الأتعاب للعبوة',
            s.labourAvg == 0 ? 'لم يحدد بعد' : '${fmtInt(s.labourAvg)} ريال'),
        const SizedBox(height: 12),
        const Text(
            'ملاحظة: عند تغيّر أسعار الأصناف في الفواتير، تتغير كل الحسابات، '
            'وبالتالي يجب مراجعة العروض وأسعار البيع.'),
      ],
    );
  }
}
