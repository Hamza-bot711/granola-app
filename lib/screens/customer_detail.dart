// صفحة تفاصيل العميل — عرض كامل غير مضغوط لبيانات العميل (الاسم، الموقع
// الكامل، الهاتف، الملاحظات)، ملخصه المالي (المدفوع/المتبقي/المبيعات)،
// وكل طلباته ودفعاتها. تُفتح بالنقر على بطاقة طلب أو صف عميل.
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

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

  static String _orDash(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? '—' : t;
  }

  @override
  Widget build(BuildContext context) {
    final orders = List<OrderItem>.of(store.ordersForCustomer(customer.id))
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final totalSales = store.totalSalesFor(customer.id);
    final totalPaid = store.totalPaidFor(customer.id);
    final totalRemaining = store.totalRemainingFor(customer.id);

    final name = _orDash(customer.name);
    final phone = _orDash(customer.phone);
    final location = _orDash(customer.location);
    final notes = customer.notes.trim();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(name)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ---- بطاقة بيانات العميل الكاملة ----
            HabbaWhiteCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: HabbaColors.green.withValues(
                          alpha: 0.12,
                        ),
                        child: const HugeIcon(
                          icon: HugeIcons.strokeRoundedUser,
                          color: HabbaColors.green,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: HabbaTextStyles.title.copyWith(
                                color: HabbaColors.green,
                              ),
                            ),
                            Text(
                              '${orders.length} طلب مسجّل',
                              style: HabbaTextStyles.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(),
                  infoRow('الهاتف', phone),
                  const SizedBox(height: 6),
                  const Text('الموقع', style: HabbaTextStyles.caption),
                  const SizedBox(height: 2),
                  Text(
                    location,
                    style: HabbaTextStyles.body.copyWith(
                      color: HabbaColors.ink,
                    ),
                  ),
                  if (notes.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    const Text('ملاحظات', style: HabbaTextStyles.caption),
                    const SizedBox(height: 2),
                    Text(
                      notes,
                      style: HabbaTextStyles.body.copyWith(
                        color: HabbaColors.ink,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ---- الملخص المالي للعميل ----
            sectionTitle('الملخص المالي'),
            HabbaWhiteCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _MoneyBox(
                          label: 'إجمالي المدفوع',
                          value: '${fmtInt(totalPaid)} ريال',
                          color: HabbaColors.green,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MoneyBox(
                          label: 'إجمالي المتبقي',
                          value: '${fmtInt(totalRemaining)} ريال',
                          color: totalRemaining > 0
                              ? HabbaColors.gold
                              : HabbaColors.green,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Divider(),
                  infoRow('إجمالي المبيعات', '${fmtInt(totalSales)} ريال'),
                  infoRow('عدد الطلبات', '${orders.length}'),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ---- كل طلبات العميل ----
            sectionTitle('طلبات العميل (${orders.length})'),
            if (orders.isEmpty)
              const EmptyState(
                icon: HugeIcons.strokeRoundedReceipt,
                message: 'لا توجد طلبات مسجّلة لهذا العميل بعد.',
              )
            else
              ...orders.map(
                (o) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _CustomerOrderCard(store: store, order: o),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MoneyBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MoneyBox({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: HabbaTextStyles.caption),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              style: HabbaTextStyles.money.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomerOrderCard extends StatelessWidget {
  final AppStore store;
  final OrderItem order;

  const _CustomerOrderCard({required this.store, required this.order});

  static String _orDash(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? '—' : t;
  }

  @override
  Widget build(BuildContext context) {
    final o = order;
    final recipeName = _orDash(store.recipeByIdOrNull(o.recipeId)?.name);
    final packageName = _orDash(store.packageByIdOrNull(o.packageId)?.name);
    final late = orderIsLate(o);
    final statusColor = HabbaStatusTokens.statusColor(o.status, isLate: late);
    final statusLabel = late && o.status != OrderStatus.delivered
        ? 'متأخر'
        : o.status.label;
    final payments = store.payments.where((p) => p.orderId == o.id).toList();
    final orderNotes = o.notes.trim();

    return HabbaWhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipeName,
                      style: HabbaTextStyles.heading.copyWith(
                        color: HabbaColors.green,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$packageName × ${o.qty}',
                      style: HabbaTextStyles.body.copyWith(
                        color: HabbaColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: statusColor),
                ),
                child: Text(
                  statusLabel,
                  style: HabbaTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w800,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(),
          infoRow('التاريخ', o.createdAt.toIso8601String().substring(0, 10)),
          infoRow('سعر البيع', '${fmtInt(o.sellTotal)} ريال'),
          infoRow('المدفوع', '${fmtInt(o.paid)} ريال'),
          infoRow('الباقي', '${fmtInt(o.remaining)} ريال'),
          if (o.deliveryCost > 0)
            infoRow('التوصيل', '${fmtInt(o.deliveryCost)} ريال'),
          if (o.source == 'whatsapp_forward') ...[
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: HabbaColors.green.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'عبر واتساب ← Muse',
                  style: HabbaTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w700,
                    color: HabbaColors.green,
                  ),
                ),
              ),
            ),
          ],
          if (orderNotes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'ملاحظة: $orderNotes',
              style: HabbaTextStyles.body.copyWith(color: HabbaColors.gold),
            ),
          ],
          if (payments.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Divider(),
            Text(
              'الدفعات (${payments.length})',
              style: HabbaTextStyles.caption.copyWith(
                fontWeight: FontWeight.w800,
                color: HabbaColors.green,
              ),
            ),
            ...payments.map(
              (p) => infoRow(
                '${p.date.toIso8601String().substring(0, 10)} — ${p.method}',
                '${fmtInt(p.amount)} ريال',
              ),
            ),
          ],
        ],
      ),
    );
  }
}
