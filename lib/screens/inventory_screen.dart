// المخزون والفواتير — تنبيه الحد الأدنى + خطة الإنتاج من المخزون
// الحالي (كم عبوة من كل وصفة تُنتج اليوم) + الفواتير.
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hugeicons/hugeicons.dart';

import '../calculator.dart';
import '../forms.dart';
import '../production_plan.dart';
import '../store.dart';
import '../theme.dart';
import 'common.dart';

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
    final plan = productionPlan(widget.store);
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
                      fontWeight: FontWeight.w700,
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
                  fontWeight: FontWeight.w800,
                ),
              ),
              subtitle: Text(
                'سعر الجرام: ${fmt(i.pricePerGram)} ريال — المخزون: ${fmt(i.stock, 0)} ${i.unit}',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w600,
                ),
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

        // ---- خطة الإنتاج من المخزون الحالي ----
        sectionTitle('خطة الإنتاج — كم عبوة تُنتج اليوم؟'),
        const Text(
          'محسوب من المخزون الحالي: القيد هو المكوّن الذي ينفد أولاً.',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w600,
            color: HabbaColors.muted,
          ),
        ),
        const SizedBox(height: 8),
        ...plan.asMap().entries.map((e) {
          final row = e.value;
          return HabbaWhiteCard(
            child: ListTile(
              dense: true,
              leading: CircleAvatar(
                backgroundColor: HabbaColors.gold.withValues(alpha: 0.14),
                child: HugeIcon(
                  icon: HugeIcons.strokeRoundedPackage01,
                  color: HabbaColors.gold,
                  size: 22,
                ),
              ),
              title: Text(
                '${row.recipe.name} — ${row.pkg.name}',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              subtitle: row.limitingIngredient != null && row.packs == 0
                  ? Text(
                      'لا يمكن الإنتاج — ${row.limitingIngredient} نفد.',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        color: Colors.red,
                      ),
                    )
                  : Text(
                      'القيد: ${row.limitingIngredient ?? '—'}',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        color: HabbaColors.muted,
                      ),
                    ),
              trailing: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: HabbaColors.green.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${row.packs} عبوة',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w900,
                    color: HabbaColors.green,
                  ),
                ),
              ),
            ),
          ).stagger(e.key);
        }),

        sectionTitle('الفواتير'),
        if (widget.store.invoices.isEmpty)
          EmptyState(
            icon: HugeIcons.strokeRoundedInvoice,
            message: 'لا توجد فواتير بعد. عند إدخال فاتورة جديدة يتحدث سعر '
                'الجرام وتتغير كل الحسابات والعروض تلقائياً.',
            ctaLabel: 'فاتورة جديدة',
            onCta: () => showInvoiceForm(context, widget.store),
          )
        else
          ...widget.store.invoices.map(
            (inv) => ListTile(
              title: Text(
                '${widget.store.ingredients.firstWhere((i) => i.id == inv.ingredientId, orElse: () => widget.store.ingredients.first).name} — ${fmtInt(inv.totalPrice)} ريال',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                'الكمية ${fmt(inv.qty, 0)} — ${inv.date.toIso8601String().substring(0, 10)}',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w600,
                ),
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