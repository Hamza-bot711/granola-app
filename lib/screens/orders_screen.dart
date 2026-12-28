// الطلبات — شريط حالة ملوّن + شارة + إجراء حسب الحالة + شرائح تصفية
// بعدّادات + شارة مصدر واتساب (موكأب f6 المعتمد).
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hugeicons/hugeicons.dart';

import '../calculator.dart';
import '../forms.dart';
import '../models.dart';
import '../notifications.dart';
import '../store.dart';
import '../theme.dart';
import 'common.dart';

class OrdersScreen extends StatefulWidget {
  final AppStore store;
  const OrdersScreen({super.key, required this.store});
  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  /// null = الكل.
  OrderStatus? _filter;

  int _countOf(OrderStatus? s) => s == null
      ? widget.store.orders.length
      : widget.store.orders.where((o) => o.status == s).length;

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
          fontWeight: FontWeight.w800,
          fontSize: 13,
          color: color,
        ),
      ),
    );
  }

  /// بطاقة طلب: شريط جانبي بلون الحالة (مميز بصرياً — معيار القبول)
  /// + شارة + تفاصيل مالية + إجراء واحد على الأقل حسب الحالة.
  Widget _orderCard(OrderItem o) {
    final c = widget.store.customerById(o.customerId);
    final late = orderIsLate(o);
    final statusColor = HabbaStatusTokens.statusColor(o.status, isLate: late);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: HabbaColors.creamCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HabbaColors.border),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: BorderDirectional(
            start: BorderSide(color: statusColor, width: 5),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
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
                          '${c?.name ?? 'عميل'} — ${widget.store.recipeById(o.recipeId).name}',
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${widget.store.packageById(o.packageId).name} × ${o.qty} — '
                          'بيع ${fmtInt(o.sellTotal)} — مدفوع ${fmtInt(o.paid)} — '
                          'باقي ${fmtInt(o.remaining)}',
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: HabbaColors.muted,
                          ),
                        ),
                        if (o.source == 'whatsapp_forward') ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: HabbaColors.green.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'عبر واتساب ← Muse',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: HabbaColors.green,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _statusPill(o),
                ],
              ),
              const SizedBox(height: 10),
              // إجراء حسب الحالة: جديد → تحويل إلى جاهز + دفعة؛
              // جاهز → تأكيد التوصيل؛ تم التوصيل → عرض الإيصال.
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (o.status == OrderStatus.newOrder)
                    ElevatedButton.icon(
                      onPressed: () {
                        widget.store.setOrderStatus(o, OrderStatus.ready);
                        NotificationService.instance
                            .notifyOrderStatus(OrderStatus.ready, c?.name ?? '');
                      },
                      icon: const HugeIcon(
                        icon: HugeIcons.strokeRoundedCheckmarkCircle01,
                        color: HabbaColors.green,
                        size: 20,
                      ),
                      label: const Text(
                        'تحويل إلى جاهز',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  if (o.status == OrderStatus.ready)
                    ElevatedButton.icon(
                      onPressed: () {
                        widget.store.setOrderStatus(o, OrderStatus.delivered);
                        NotificationService.instance.notifyOrderStatus(
                          OrderStatus.delivered,
                          c?.name ?? '',
                        );
                      },
                      icon: const HugeIcon(
                        icon: HugeIcons.strokeRoundedDeliveryTruck01,
                        color: HabbaColors.green,
                        size: 20,
                      ),
                      label: const Text(
                        'تأكيد التوصيل',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  if (o.status == OrderStatus.delivered)
                    OutlinedButton.icon(
                      onPressed: () => _showReceipt(o),
                      icon: const HugeIcon(
                        icon: HugeIcons.strokeRoundedReceiptText,
                        color: HabbaColors.green,
                        size: 20,
                      ),
                      label: const Text(
                        'عرض الإيصال',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: HabbaColors.border),
                        foregroundColor: HabbaColors.green,
                      ),
                    ),
                  if (o.remaining > 0)
                    OutlinedButton.icon(
                      onPressed: () =>
                          showPaymentSheet(context, widget.store, o),
                      icon: const HugeIcon(
                        icon: HugeIcons.strokeRoundedWallet01,
                        color: HabbaColors.gold,
                        size: 20,
                      ),
                      label: const Text(
                        'تسجيل دفعة',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: HabbaColors.gold),
                        foregroundColor: HabbaColors.green,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  /// إيصال الطلب: التفاصيل + الدفعات المسجلة.
  void _showReceipt(OrderItem o) {
    final c = widget.store.customerById(o.customerId);
    final payments = widget.store.payments
        .where((p) => p.orderId == o.id)
        .toList();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: HabbaColors.creamCard,
        title: Text(
          'إيصال — ${c?.name ?? 'عميل'}',
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w800,
            color: HabbaColors.green,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.store.recipeById(o.recipeId).name} — '
              '${widget.store.packageById(o.packageId).name} × ${o.qty}',
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontWeight: FontWeight.w700,
              ),
            ),
            const Divider(),
            infoRow('البيع', '${fmtInt(o.sellTotal)} ريال'),
            infoRow('المدفوع', '${fmtInt(o.paid)} ريال'),
            infoRow('الباقي', '${fmtInt(o.remaining)} ريال'),
            infoRow('التوصيل', '${fmtInt(o.deliveryCost)} ريال'),
            infoRow(
              'التاريخ',
              o.createdAt.toIso8601String().substring(0, 10),
            ),
            if (payments.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'الدفعات:',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w800,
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
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'إغلاق',
              style: TextStyle(fontFamily: 'Cairo'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orders = _filter == null
        ? widget.store.orders
        : widget.store.orders.where((o) => o.status == _filter).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionTitle('الطلبات'),
        // شرائح تصفية بعدّادات (موكأب f6).
        Wrap(
          spacing: 8,
          children: [
            _FilterChip(
              label: 'الكل (${_countOf(null)})',
              selected: _filter == null,
              onTap: () => setState(() => _filter = null),
            ),
            _FilterChip(
              label: 'جديد (${_countOf(OrderStatus.newOrder)})',
              selected: _filter == OrderStatus.newOrder,
              color: HabbaStatusTokens.newOrder,
              onTap: () => setState(() => _filter = OrderStatus.newOrder),
            ),
            _FilterChip(
              label: 'جاهز (${_countOf(OrderStatus.ready)})',
              selected: _filter == OrderStatus.ready,
              color: HabbaStatusTokens.ready,
              onTap: () => setState(() => _filter = OrderStatus.ready),
            ),
            _FilterChip(
              label: 'تم التوصيل (${_countOf(OrderStatus.delivered)})',
              selected: _filter == OrderStatus.delivered,
              color: HabbaStatusTokens.delivered,
              onTap: () => setState(() => _filter = OrderStatus.delivered),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (widget.store.customers.isEmpty)
          EmptyState(
            icon: HugeIcons.strokeRoundedUserGroup,
            message: 'أضف عميلاً أولاً من شاشة العملاء، ثم سجّل طلبه هنا.',
          )
        else if (orders.isEmpty)
          EmptyState(
            icon: HugeIcons.strokeRoundedReceipt,
            message: _filter == null
                ? 'لا توجد طلبات بعد — سجّل أول طلب.'
                : 'لا توجد طلبات بهذه الحالة.',
            ctaLabel: _filter == null ? 'تسجيل طلب جديد' : null,
            onCta: _filter == null
                ? () => showOrderForm(context, widget.store)
                : null,
          )
        else
          ...orders.map(_orderCard),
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
          label: const Text(
            'طلب جديد',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontWeight: FontWeight.w800,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: HabbaColors.gold,
            foregroundColor: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          margin: const EdgeInsets.only(top: 2),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: HabbaColors.green.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: HabbaColors.border),
          ),
          child: const Text(
            'الأوردرات من واتساب: حوّل رسالة الأوردر إلى Muse في واتساب، '
            'وهو يقيّدها ويرفعها إلى Appwrite، والتطبيق ينزّلها بالمزامنة.',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontWeight: FontWeight.w600,
              height: 1.5,
              color: HabbaColors.muted,
            ),
          ),
        ),
      ],
    );
  }
}

/// شريحة تصفية بحالة الطلب.
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color = HabbaColors.green,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontFamily: 'Cairo',
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : HabbaColors.ink,
        ),
      ),
      selected: selected,
      selectedColor: color,
      backgroundColor: HabbaColors.creamCard,
      side: BorderSide(
        color: selected ? color : HabbaColors.border,
      ),
      onSelected: (_) => onTap(),
    );
  }
}