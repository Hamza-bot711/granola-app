// شاشات التطبيق — عربي RTL، أرقام بالريال اليمني.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'calculator.dart';
import 'models.dart';
import 'store.dart';

const teal = Color(0xFF0A2A34);
const gold = Color(0xFFD4AF37);

Widget sectionTitle(String t) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(t,
          style: const TextStyle(
              fontSize: 18, fontWeight: FontWeight.bold, color: teal)),
    );

Widget infoRow(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 15)),
          Text(value,
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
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
        Card(
          color: teal,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ملخص اليوم',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('المبيعات: ${fmtInt(store.totalSales)} ريال',
                    style: const TextStyle(color: Colors.white)),
                Text('المدفوع: ${fmtInt(store.totalPaid)} ريال',
                    style: const TextStyle(color: Colors.white)),
                Text('الباقي على العملاء: ${fmtInt(store.totalRemaining)} ريال',
                    style: const TextStyle(color: Colors.white)),
                Text('الربح الصافي التقديري: ${fmtInt(store.totalProfit)} ريال',
                    style: const TextStyle(
                        color: gold, fontWeight: FontWeight.bold)),
                Text('الطلبات: ${store.orders.length} — العملاء: ${store.customers.length}',
                    style: const TextStyle(color: Colors.white)),
              ],
            ),
          ),
        ),
        sectionTitle('تذكير وإشعارات'),
        if (rems.isEmpty)
          const Text('لا توجد تذكيرات حالياً.')
        else
          ...rems.map((r) => Card(
              child: ListTile(
                  leading: const Icon(Icons.notifications, color: gold),
                  title: Text(r)))),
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
                icon: const Icon(Icons.remove_circle, size: 36, color: teal),
                onPressed: oats > 1
                    ? () => setState(() => oats -= 1)
                    : null),
            Text('${oats.toStringAsFixed(0)} غ شوفان',
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            IconButton(
                icon: const Icon(Icons.add_circle, size: 36, color: teal),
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
        ...baseIngredients.map((b) {
          final g = calc.grams[b.id] ?? 0;
          final c = calc.costs[b.id] ?? 0;
          return infoRow('${b.name}: ${fmt(g, 1)} غ', '${fmtInt(c)} ريال');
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
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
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
        const Text(
            'إذا تغيّر سعر أي صنف في الفواتير، تتغير كل الحسابات والعروض تلقائياً.'),
        ...widget.store.recipes.map((r) {
          final calc = calculateBatch(
              recipe: r, oatsGrams: 50, prices: widget.store.currentPrices);
          return Card(
            child: ListTile(
              title: Text(r.name),
              subtitle: Text(r.isPlaceholder
                  ? 'قيد التحديد — الكمية والسعر لم يحددا بعد'
                  : 'سعر الجرام: ${fmt(calc.pricePerGram)} ريال — الوزن: ${fmt(calc.finalWeight, 0)}غ'),
              trailing: Text('${fmtInt(calc.totalCost)} ريال'),
            ),
          );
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
        ...widget.store.packages.map((p) => Card(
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
            return Card(
              child: ListTile(
                title: Text(c.name),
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
            return Card(
              child: ListTile(
                title: Text(
                    '${c?.name ?? 'عميل'} — ${widget.store.recipeById(o.recipeId).name}'),
                subtitle: Text(
                    '${widget.store.packageById(o.packageId).name} × ${o.qty} — '
                    'بيع ${fmtInt(o.sellTotal)} — مدفوع ${fmtInt(o.paid)} — '
                    'باقي ${fmtInt(o.remaining)} — ${o.status.label}'),
                trailing: IconButton(
                  icon: const Icon(Icons.check_circle, color: teal),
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
        ...widget.store.ingredients.map((i) => Card(
              child: ListTile(
                title: Text(i.name),
                subtitle: Text(
                    'سعر الجرام: ${fmt(i.pricePerGram)} ريال — المخزون: ${fmt(i.stock, 0)} ${i.unit}'),
                trailing: i.stock <= i.minStock
                    ? const Icon(Icons.warning, color: Colors.red)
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
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('تم نسخ تقرير CSV — الصقه في Excel')));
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
