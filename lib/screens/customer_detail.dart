// صفحة تفاصيل الزبون — عرض أنيق غير محشور: بيانات الزبون كاملة
// (الاسم، الموقع الكامل، الهاتف) + كل طلباته + إجمالي المدفوع/الباقي.
// القوائم تعرض مقتطفات فقط؛ هذه الصفحة تعرض كل شيء.
// تُفتح بالضغط على بطاقة طلب أو على صف عميل في شاشة العملاء.
import 'package:flutter/material.dart';

import '../calculator.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import 'common.dart';

class CustomerDetailScreen extends StatelessWidget {
  final AppStore store;
  final Customer customer;
  const CustomerDetailScreen({
    super.key,
    required this.store,
    required this.customer,
  });

  @override
  Widget build(BuildContext context) {
    final c = customer;
    final orders = store.ordersForCustomer(c.id);
    final totalSales = orders.fold(0.0, (s, o) => s + o.sellTotal);
    final totalPaid = store.totalPaidFor(c.id);
    final totalRemaining = store.totalRemainingFor(c.id);

    return Scaffold(
      appBar: AppBar(title: Text(c.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          HabbaWhiteCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: HabbaColors.green.withValues(
                        alpha: 0.12,
                      ),
                      child: Text(
                        c.name.trim().isNotEmpty ? c.name.trim()[0] : '؟',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: HabbaColors.green,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        c.name,
                        style: HabbaTextStyles.title,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                infoRow(
                  'الهاتف',
                  c.phone.trim().isNotEmpty ? c.phone.trim() : '—',
                ),
                infoRow(
                  'الموقع',
                  c.location.trim().isNotEmpty ? c.location.trim() : '—',
                ),
                if (c.notes.trim().isNotEmpty)
                  infoRow('ملاحظات', c.notes.trim()),
                infoRow('عدد الطلبات', '${orders.length}'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          HabbaWhiteCard(
            child: Column(
              children: [
                infoRow('إجمالي المبيعات', '${fmtInt(totalSales)} ريال'),
                infoRow('إجمالي المدفوع', '${fmtInt(totalPaid)} ريال'),
                infoRow(
                  'إجمالي الباقي',
                  '${fmtInt(totalRemaining)} ريال',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          sectionTitle('طلبات الزبون'),
          if (orders.isEmpty)
            const Text(
              'لا توجد طلبات لهذا الزبون بعد.',
              style: TextStyle(fontFamily: 'Cairo', color: HabbaColors.muted),
            )
          else
            ...orders.map((o) {
              final recipe = store.recipeByIdOrNull(o.recipeId);
              final package = store.packageByIdOrNull(o.packageId);
              return HabbaWhiteCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${recipe?.name ?? '—'} — ${package?.name ?? '—'} × ${o.qty}',
                      style: HabbaTextStyles.heading,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'بيع ${fmtInt(o.sellTotal)} — دفع ${fmtInt(o.paid)} — '
                      'باقي ${fmtInt(o.remaining)} — ${o.status.label}',
                      style: HabbaTextStyles.body,
                    ),
                    Text(
                      'التاريخ: ${o.createdAt.toIso8601String().substring(0, 10)}',
                      style: HabbaTextStyles.caption,
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
