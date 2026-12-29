// نماذج الإدخال الكاملة (bottom sheets) — طلب، دفعة، فاتورة، وصفة، عبوة.
// عربي RTL، خط Cairo، هوية حَبّة (كريمي/أخضر/ذهبي). الحفظ محلي عبر AppStore.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';

import 'calculator.dart';
import 'models.dart';
import 'notifications.dart';
import 'store.dart';
import 'theme.dart';

final _numKeyboard = TextInputType.numberWithOptions(decimal: true);
final _numberFormatter = FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'));

Widget _sheetHeader(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
      child: Row(
        children: [
          const HugeIcon(
              icon: HugeIcons.strokeRoundedNotebook01,
              color: HabbaColors.gold, size: 26),
          const SizedBox(width: 10),
          Text(title,
              style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: HabbaColors.green)),
        ],
      ),
    );

double _parseNum(String s, [double fallback = 0]) =>
    double.tryParse(s.trim().replaceAll(',', '')) ?? fallback;

int _parseQty(String s) =>
    (int.tryParse(s.trim()) ?? _parseNum(s).round()).clamp(0, 9999);

Future<void> _submit(BuildContext context, Future<void> Function() save) async {
  await save();
  if (context.mounted) Navigator.of(context).pop();
}

// ---------- نموذج الطلب الكامل (إدخال جديد أو تعديل طلب قائم) ----------
// [existing] غيرnull = وضع التعديل: تعبئة مسبقة من الطلب (يشمل طلبات
// الواتساب المسحوبة من Appwrite) وحفظ عبر store.updateOrder بتسوية مخزون.
// بلا عملاء: حقل «عميل جديد» داخل النموذج نفسه (قرار البطاقة: إدخال سلس
// دون إجبار المستخدم على زيارة شاشة العملاء أولاً).
Future<void> showOrderForm(BuildContext context, AppStore store,
    {OrderItem? existing, String? initialRecipeId}) {
  final bool needNewCustomer = existing == null && store.customers.isEmpty;
  final nameCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final locationCtrl = TextEditingController();

  String? customerId = existing != null
      ? (existing.customerId.isNotEmpty &&
                store.customers
                        .where((c) => c.id == existing.customerId)
                        .length ==
                    1
            ? existing.customerId
            : null)
      : (store.customers.isNotEmpty ? store.customers.first.id : null);
  String recipeId =
      existing != null &&
          store.recipes.where((r) => r.id == existing.recipeId).length == 1
      ? existing.recipeId
      : (initialRecipeId != null &&
              store.recipes.any((r) => r.id == initialRecipeId)
          ? initialRecipeId
          : (store.recipes.isNotEmpty ? store.recipes.first.id : 'plain'));
  String packageId =
      existing != null &&
          store.packages.where((p) => p.id == existing.packageId).length == 1
      ? existing.packageId
      : (store.packages.isNotEmpty ? store.packages.first.id : 'round');
  final qtyCtrl = TextEditingController(text: '${existing?.qty ?? 1}');
  final sellCtrl = TextEditingController(
      text: existing != null
          ? existing.sellTotal.toStringAsFixed(0)
          : '');
  final paidCtrl =
      TextEditingController(text: '${existing?.paid.toStringAsFixed(0) ?? '0'}');
  final deliveryCtrl = TextEditingController(
      text: (existing?.deliveryCost ?? store.settings.deliveryPerOrder)
          .toStringAsFixed(0));
  final notesCtrl = TextEditingController(text: existing?.notes ?? '');
  bool sellTouched = existing != null;

  double defaultSell() {
    final pkg = store.packages.where((p) => p.id == packageId);
    final q = _parseQty(qtyCtrl.text);
    return (pkg.isNotEmpty ? pkg.first.sellPrice : 0.0) * q;
  }

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: HabbaColors.cream,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => StatefulBuilder(
      builder: (context, setSheetState) {
        final sellPreview = defaultSell();
        if (!sellTouched && sellCtrl.text.isEmpty) {
          sellCtrl.text = sellPreview.toStringAsFixed(0);
        }
        return Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _sheetHeader(
                    existing == null ? 'تسجيل طلب جديد' : 'تعديل الطلب'),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (needNewCustomer) ...[
                        // لا عملاء بعد: إدخال العميل من داخل النموذج نفسه.
                        TextField(
                          controller: nameCtrl,
                          decoration: const InputDecoration(
                              labelText: 'اسم العميل *'),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                              labelText: 'هاتف العميل (اختياري)'),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: locationCtrl,
                          decoration: const InputDecoration(
                              labelText: 'الموقع'),
                        ),
                      ] else ...[
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: customerId != null &&
                                  store.customers
                                          .where((c) => c.id == customerId)
                                          .length ==
                                      1
                              ? customerId
                              : null,
                          hint: const Text(
                            'اختر العميل (اختياري)',
                            style: TextStyle(fontFamily: 'Cairo'),
                          ),
                          decoration:
                              const InputDecoration(labelText: 'العميل'),
                          items: store.customers
                              .map((c) => DropdownMenuItem<String>(
                                  value: c.id,
                                  child: Text(c.name,
                                      overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) =>
                              setSheetState(() => customerId = v),
                        ),
                      ],
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: store.recipes
                                    .where((r) => r.id == recipeId)
                                    .length ==
                                1
                            ? recipeId
                            : null,
                        hint: const Text(
                          'اختر الوصفة',
                          style: TextStyle(fontFamily: 'Cairo'),
                        ),
                        decoration:
                            const InputDecoration(labelText: 'الوصفة'),
                        items: store.recipes
                            .map((r) => DropdownMenuItem(
                                value: r.id,
                                child: Text(r.name,
                                    overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setSheetState(() => recipeId = v);
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: store.packages
                                    .where((p) => p.id == packageId)
                                    .length ==
                                1
                            ? packageId
                            : null,
                        hint: const Text(
                          'اختر العبوة',
                          style: TextStyle(fontFamily: 'Cairo'),
                        ),
                        decoration:
                            const InputDecoration(labelText: 'العبوة'),
                        items: store.packages
                            .map((p) => DropdownMenuItem(
                                value: p.id,
                                child: Text(
                                    '${p.name} — ${fmtInt(p.capacityGrams)}غ — ${fmtInt(p.sellPrice)} ر.ي',
                                    overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          setSheetState(() {
                            packageId = v;
                            sellTouched = false;
                            sellCtrl.text = defaultSell().toStringAsFixed(0);
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(
                          child: TextField(
                            controller: qtyCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: [_numberFormatter],
                            decoration: const InputDecoration(
                                labelText: 'الكمية (عبوة)'),
                            onChanged: (_) => setSheetState(() {
                              if (!sellTouched) {
                                sellCtrl.text =
                                    defaultSell().toStringAsFixed(0);
                              }
                            }),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: sellCtrl,
                            keyboardType: _numKeyboard,
                            inputFormatters: [_numberFormatter],
                            decoration: const InputDecoration(
                                labelText: 'سعر البيع الكلي'),
                            onChanged: (_) => sellTouched = true,
                          ),
                        ),
                      ]),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(
                          child: TextField(
                            controller: paidCtrl,
                            keyboardType: _numKeyboard,
                            inputFormatters: [_numberFormatter],
                            decoration: const InputDecoration(
                                labelText: 'المدفوع الآن'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: deliveryCtrl,
                            keyboardType: _numKeyboard,
                            inputFormatters: [_numberFormatter],
                            decoration: const InputDecoration(
                                labelText: 'التوصيل'),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 12),
                      TextField(
                        controller: notesCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                            labelText: 'ملاحظات (اختياري)',
                            hintText: 'مثال: بدون سمسم — التسليم مساء'),
                      ),
                      const SizedBox(height: 6),
                      Text(
                          'الباقي بعد الحفظ: '
                          '${fmtInt(sellPreview - _parseNum(paidCtrl.text))} ريال',
                          style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontWeight: FontWeight.w800,
                              color: HabbaColors.muted)),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        icon: HugeIcon(
                            icon: existing == null
                                ? HugeIcons.strokeRoundedShoppingBag02
                                : HugeIcons.strokeRoundedPencilEdit01,
                            color: HabbaColors.green, size: 22),
                        label: Text(existing == null
                            ? 'تسجيل الطلب وخصم المخزون'
                            : 'حفظ التعديلات'),
                        onPressed: () {
                          if (store.recipes.isEmpty ||
                              store.packages.isEmpty) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text('أضف وصفة وعبوة أولاً.',
                                          style: TextStyle(
                                              fontFamily: 'Cairo'))));
                            }
                            return;
                          }
                          if (needNewCustomer &&
                              nameCtrl.text.trim().isEmpty) {
                            // اسم العميل إلزامي في وضع «عميل جديد».
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text('اكتب اسم العميل أولاً.',
                                          style: TextStyle(
                                              fontFamily: 'Cairo'))));
                            }
                            return;
                          }
                          _submit(context, () async {
                            if (needNewCustomer) {
                              customerId = store
                                  .addCustomer(
                                    nameCtrl.text.trim(),
                                    phoneCtrl.text.trim(),
                                    locationCtrl.text.trim(),
                                  )
                                  .id;
                            }
                            final effectiveCustomerId =
                                customerId ?? existing?.customerId ?? '';
                            if (existing == null) {
                              store.addOrder(
                                customerId: effectiveCustomerId,
                                recipeId: recipeId,
                                packageId: packageId,
                                qty: _parseQty(qtyCtrl.text).clamp(1, 9999),
                                sellTotal: _parseNum(sellCtrl.text, sellPreview),
                                paid: _parseNum(paidCtrl.text),
                                deliveryCost: _parseNum(deliveryCtrl.text),
                                source: 'manual',
                              );
                              // إشعار جهاز: طلب جديد (اعتماد حمزة — إشعارات
                              // على كل شيء). بلا تهيئة (اختبار/ويب): no-op.
                              final custName =
                                  store.customerById(effectiveCustomerId)?.name ??
                                  '—';
                              final recipeName =
                                  store.recipeByIdOrNull(recipeId)?.name ?? '—';
                              NotificationService.instance.notifyNewOrder(
                                custName,
                                '$recipeName × ${_parseQty(qtyCtrl.text)}',
                              );
                            } else {
                              store.updateOrder(
                                existing,
                                customerId: effectiveCustomerId,
                                recipeId: recipeId,
                                packageId: packageId,
                                qty: _parseQty(qtyCtrl.text).clamp(1, 9999),
                                sellTotal: _parseNum(sellCtrl.text, sellPreview),
                                paid: _parseNum(paidCtrl.text),
                                deliveryCost: _parseNum(deliveryCtrl.text),
                                notes: notesCtrl.text.trim(),
                              );
                            }
                          if (context.mounted) {
                            final low = store.lowStock;
                            final msg = low.isEmpty
                                ? (existing == null
                                    ? 'تم تسجيل الطلب — المخزون خُصم تلقائياً.'
                                    : 'تم حفظ التعديلات — سُوّي المخزون تلقائياً.')
                                : (existing == null
                                    ? 'تم تسجيل الطلب. تنبيه مخزون منخفض: '
                                        '${low.map((i) => i.name).join('، ')}'
                                    : 'تم حفظ التعديلات. تنبيه مخزون منخفض: '
                                        '${low.map((i) => i.name).join('، ')}');
                            ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text(msg,
                                        style: const TextStyle(
                                            fontFamily: 'Cairo'))));
                          }
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

// ---------- تسجيل دفعة لطلب ----------
Future<void> showPaymentSheet(
    BuildContext context, AppStore store, OrderItem order) async {
  final amountCtrl =
      TextEditingController(text: order.remaining.toStringAsFixed(0));
  String method = 'نقدي';
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: HabbaColors.cream,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: StatefulBuilder(
        builder: (context, setSheetState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHeader('تسجيل دفعة'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                      'الباقي الحالي: ${fmtInt(order.remaining)} ريال',
                      style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.w800,
                          color: HabbaColors.muted)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: _numKeyboard,
                    inputFormatters: [_numberFormatter],
                    decoration:
                        const InputDecoration(labelText: 'مبلغ الدفعة'),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: ['نقدي', 'تحويل', 'محفظه'].map((m) {
                      final sel = method == m;
                      return ChoiceChip(
                        label: Text(m,
                            style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontWeight: FontWeight.w800)),
                        selected: sel,
                        selectedColor: HabbaColors.gold,
                        onSelected: (_) =>
                            setSheetState(() => method = m),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    icon: const HugeIcon(
                        icon: HugeIcons.strokeRoundedWallet01,
                        color: HabbaColors.green, size: 22),
                    label: const Text('تسجيل الدفعة'),
                    onPressed: () => _submit(context, () async {
                      final amount = _parseNum(amountCtrl.text);
                      if (amount > 0) {
                        store.addPayment(order.id, amount, method);
                      }
                    }),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// ---------- فاتورة جديدة ----------
Future<void> showInvoiceForm(BuildContext context, AppStore store) {
  if (store.ingredients.isEmpty) return showDialog(context: context, builder: (c) => AlertDialog(content: const Text('لا توجد مكونات بعد.')));
  String ingredientId = store.ingredients.first.id;
  final supplierCtrl = TextEditingController();
  final qtyCtrl = TextEditingController();
  final priceCtrl = TextEditingController();
  DateTime date = DateTime.now();

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: HabbaColors.cream,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => StatefulBuilder(
      builder: (context, setSheetState) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sheetHeader('فاتورة مشتريات'),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: store.ingredients
                                  .where((i) => i.id == ingredientId)
                                  .length ==
                              1
                          ? ingredientId
                          : null,
                      hint: const Text(
                        'اختر الصنف',
                        style: TextStyle(fontFamily: 'Cairo'),
                      ),
                      decoration: const InputDecoration(labelText: 'الصنف'),
                      items: store.ingredients
                          .map((i) => DropdownMenuItem(
                              value: i.id,
                              child: Text(
                                  '${i.name} (${fmt(i.pricePerGram, 2)}/${i.unit})',
                                  overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setSheetState(() => ingredientId = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: supplierCtrl,
                      decoration:
                          const InputDecoration(labelText: 'المورّد (اختياري)'),
                    ),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(
                        child: TextField(
                          controller: qtyCtrl,
                          keyboardType: _numKeyboard,
                          inputFormatters: [_numberFormatter],
                          decoration: const InputDecoration(
                              labelText: 'الكمية (غ / مل)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: priceCtrl,
                          keyboardType: _numKeyboard,
                          inputFormatters: [_numberFormatter],
                          decoration: const InputDecoration(
                              labelText: 'سعر الوحدة'),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      icon: const HugeIcon(
                          icon: HugeIcons.strokeRoundedCalendar03,
                          color: HabbaColors.green, size: 20),
                      label: Text(
                          'التاريخ: ${date.toIso8601String().substring(0, 10)}'),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: date,
                          firstDate: DateTime(2024),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setSheetState(() => date = picked);
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      icon: const HugeIcon(
                          icon: HugeIcons.strokeRoundedAddCircle,
                          color: HabbaColors.green, size: 22),
                      label: const Text('حفظ الفاتورة وتحديث السعر'),
                      onPressed: () => _submit(context, () async {
                        final qty = _parseNum(qtyCtrl.text);
                        final price = _parseNum(priceCtrl.text);
                        if (qty <= 0 || price <= 0) return;
                        store.addInvoice(
                            ingredientId, supplierCtrl.text, qty,
                            qty * price, date: date);
                      }),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                        'عند الحفظ يتحدّث سعر الجرام في كل التطبيق: '
                        'الحاسبة، الوصفات، العبوات، والتقارير.',
                        style: TextStyle(
                            fontFamily: 'Cairo',
                            fontWeight: FontWeight.w800,
                            color: HabbaColors.muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// ---------- محرر الوصفة ----------
class _FlavourRow {
  String ingredientId;
  final TextEditingController grams;
  final TextEditingController price;
  _FlavourRow(this.ingredientId, this.grams, this.price);
}

Future<void> showRecipeEditor(
    BuildContext context, AppStore store,
    {Recipe? existing}) {
  String priceTextFor(String ingredientId) {
    final p = store.ingredientById(ingredientId)?.pricePerGram ?? 0;
    if (p <= 0) return '0';
    return p == p.roundToDouble() ? p.toStringAsFixed(0) : fmt(p, 2);
  }

  final nameCtrl =
      TextEditingController(text: existing?.name ?? '');
  final weightCtrl = TextEditingController(
      text: existing != null
          ? existing.finalWeightPer200gBase.toStringAsFixed(0)
          : '');
  final rows = <_FlavourRow>[
    for (final f in existing?.flavour ?? const <FlavourItem>[])
      _FlavourRow(
        f.ingredientId,
        TextEditingController(text: f.gramsPer200gBase.toStringAsFixed(0)),
        TextEditingController(text: priceTextFor(f.ingredientId)),
      ),
  ];

  double computedWeight() {
    final draft = Recipe(
      id: existing?.id ?? '',
      name: nameCtrl.text.trim(),
      flavour: [
        for (final r in rows)
          if (_parseNum(r.grams.text) > 0)
            FlavourItem(r.ingredientId, _parseNum(r.grams.text)),
      ],
      finalWeightPer200gBase: 0,
    );
    return recipeDryWeight(draft);
  }

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: HabbaColors.cream,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => StatefulBuilder(
      builder: (context, setSheetState) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sheetHeader(existing == null ? 'وصفة جديدة' : 'تعديل الوصفة'),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                          labelText: 'اسم الوصفة (مثال: زبيب + دبس تمر)'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: weightCtrl,
                      keyboardType: _numKeyboard,
                      inputFormatters: [_numberFormatter],
                      decoration: InputDecoration(
                          labelText: 'الوزن النهائي للوصفة (غ)',
                          helperText:
                              'المحسوب من المكونات: ${fmtInt(computedWeight())} غ — اتركه فارغاً لاستخدام المحسوب',
                          helperMaxLines: 2),
                    ),
                    const SizedBox(height: 12),
                    const Divider(),
                    ...rows.asMap().entries.map((e) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(children: [
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    initialValue: store.ingredients
                                                .where((i) =>
                                                    i.id ==
                                                    e.value.ingredientId)
                                                .length ==
                                            1
                                        ? e.value.ingredientId
                                        : null,
                                    hint: const Text(
                                      'اختر المكوّن',
                                      style: TextStyle(fontFamily: 'Cairo'),
                                    ),
                                    decoration: const InputDecoration(
                                        labelText: 'المكوّن'),
                                    isExpanded: true,
                                    items: store.ingredients
                                        .map((i) => DropdownMenuItem(
                                            value: i.id,
                                            child: Text(i.name,
                                                overflow:
                                                    TextOverflow.ellipsis)))
                                        .toList(),
                                    onChanged: (v) {
                                      if (v != null) {
                                        setSheetState(() {
                                          e.value.ingredientId = v;
                                          e.value.price.text = priceTextFor(v);
                                        });
                                      }
                                    },
                                  ),
                                ),
                                IconButton(
                                  icon: const HugeIcon(
                                      icon: HugeIcons.strokeRoundedDelete02,
                                      color: Colors.red, size: 22),
                                  onPressed: () => setSheetState(
                                      () => rows.removeAt(e.key)),
                                ),
                              ]),
                              const SizedBox(height: 8),
                              Row(children: [
                                Expanded(
                                  child: TextField(
                                    controller: e.value.grams,
                                    keyboardType: _numKeyboard,
                                    inputFormatters: [_numberFormatter],
                                    decoration: const InputDecoration(
                                        labelText: 'جرام'),
                                    onChanged: (_) => setSheetState(() {}),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: e.value.price,
                                    keyboardType: _numKeyboard,
                                    inputFormatters: [_numberFormatter],
                                    decoration: const InputDecoration(
                                        labelText: 'سعر الغرام'),
                                  ),
                                ),
                              ]),
                            ],
                          ),
                        )),
                    TextButton.icon(
                      icon: const HugeIcon(
                          icon: HugeIcons.strokeRoundedAddCircle,
                          color: HabbaColors.gold, size: 20),
                      label: const Text('إضافة نكهة',
                          style: TextStyle(
                              fontFamily: 'Cairo',
                              fontWeight: FontWeight.w900)),
                      onPressed: () => setSheetState(() {
                        final id = store.ingredients.isNotEmpty
                            ? store.ingredients.first.id
                            : 'oats';
                        rows.add(_FlavourRow(
                          id,
                          TextEditingController(),
                          TextEditingController(text: priceTextFor(id)),
                        ));
                      }),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      icon: const HugeIcon(
                          icon: HugeIcons.strokeRoundedCookingPot,
                          color: HabbaColors.green, size: 22),
                      label: Text(
                          existing == null ? 'إضافة الوصفة' : 'حفظ التعديلات'),
                      onPressed: () => _submit(context, () async {
                        final flavour = <FlavourItem>[];
                        for (final r in rows) {
                          final g = _parseNum(r.grams.text);
                          if (g > 0) {
                            flavour.add(FlavourItem(r.ingredientId, g));
                            final enteredPrice = _parseNum(r.price.text);
                            if (enteredPrice > 0) {
                              store.updateIngredientPrice(
                                  r.ingredientId, enteredPrice);
                            }
                          }
                        }
                        final enteredWeight = _parseNum(weightCtrl.text, 0);
                        store.upsertRecipe(
                          id: existing?.id,
                          name: nameCtrl.text.trim().isEmpty
                              ? 'وصفة بدون اسم'
                              : nameCtrl.text.trim(),
                          flavour: flavour,
                          finalWeightPer200gBase:
                              enteredWeight > 0 ? enteredWeight : 0,
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// ---------- محرر العبوة ----------
Future<void> showPackageEditor(
    BuildContext context, AppStore store,
    {Package? existing}) {
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final capCtrl = TextEditingController(
      text: (existing?.capacityGrams ?? 100).toStringAsFixed(0));
  final weightCtrl = TextEditingController(
      text: (existing?.packageWeightGrams ?? 0).toStringAsFixed(0));
  final buyCtrl =
      TextEditingController(text: (existing?.packagePrice ?? 0).toStringAsFixed(0));
  final sellCtrl = TextEditingController(
      text: existing != null
          ? existing.sellPrice.toStringAsFixed(0)
          : '');

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: HabbaColors.cream,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHeader(existing == null ? 'عبوة جديدة' : 'تعديل العبوة'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'اسم العبوة'),
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: TextField(
                        controller: capCtrl,
                        keyboardType: _numKeyboard,
                        inputFormatters: [_numberFormatter],
                        decoration:
                            const InputDecoration(labelText: 'السعة (غرام)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: weightCtrl,
                        keyboardType: _numKeyboard,
                        inputFormatters: [_numberFormatter],
                        decoration:
                            const InputDecoration(labelText: 'وزن العبوة (غ)'),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: TextField(
                        controller: buyCtrl,
                        keyboardType: _numKeyboard,
                        inputFormatters: [_numberFormatter],
                        decoration: const InputDecoration(
                            labelText: 'سعر الشراء'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: sellCtrl,
                        keyboardType: _numKeyboard,
                        inputFormatters: [_numberFormatter],
                        decoration:
                            const InputDecoration(labelText: 'سعر البيع'),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    icon: const HugeIcon(
                        icon: HugeIcons.strokeRoundedCheckmarkCircle01,
                        color: HabbaColors.green, size: 22),
                    label: Text(
                        existing == null ? 'إضافة العبوة' : 'حفظ التعديلات'),
                    onPressed: () => _submit(context, () async {
                      store.upsertPackage(
                        id: existing?.id,
                        name: nameCtrl.text.trim().isEmpty
                            ? 'عبوة بدون اسم'
                            : nameCtrl.text.trim(),
                        capacityGrams: _parseNum(capCtrl.text),
                        packageWeightGrams: _parseNum(weightCtrl.text),
                        packagePrice: _parseNum(buyCtrl.text),
                        sellPrice: _parseNum(sellCtrl.text),
                      );
                    }),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}