// الطلبات — نافذة تبويبات واحدة (الكل / جديد / جاهز / تم التوصيل):
// يتنقل حمزة بينها بالضغط على التبويب أو بالسحب يميناً/يساراً (TabBarView).
// كل تبويب قائمة builder كسولة (تمرير سريع) + بطاقة طلب كاملة الحقول:
// اسم الزبون · الموقع · كم دفع · كم باقي · الوصفة + العبوة × الكمية.
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hugeicons/hugeicons.dart';

import '../calculator.dart';
import '../forms.dart';
import '../models.dart';
import '../notifications.dart';
import '../store.dart';
import '../sync_manager.dart';
import '../theme.dart';
import 'common.dart';
import 'customer_detail.dart';

class OrdersScreen extends StatefulWidget {
  final AppStore store;
  const OrdersScreen({super.key, required this.store});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  static const _tabs = <OrderStatus?>[
    null,
    OrderStatus.newOrder,
    OrderStatus.ready,
    OrderStatus.delivered,
  ];

  bool _syncing = false;

  int _countOf(OrderStatus? s) => s == null
      ? widget.store.orders.length
      : widget.store.orders.where((o) => o.status == s).length;

  String _tabLabel(OrderStatus? s) {
    final n = _countOf(s);
    return s == null ? 'الكل ($n)' : '${s.label} ($n)';
  }

  Future<void> _syncNow() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    late final SyncResult result;
    try {
      result = await SyncManager(widget.store).syncAll();
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          result.message,
          style: const TextStyle(fontFamily: 'Cairo'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: _tabs.length,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Row(
              children: [
                Expanded(child: sectionTitle('الطلبات')),
                IconButton(
                  tooltip: 'مزامنة الآن',
                  onPressed: _syncing ? null : _syncNow,
                  icon: _syncing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: HabbaColors.green,
                          ),
                        )
                      : const HugeIcon(
                          icon: HugeIcons.strokeRoundedRefresh,
                          color: HabbaColors.green,
                          size: 22,
                        ),
                ),
              ],
            ),
          ),
          // تبويبات واحدة يتنقل بينها بالضغط أو بالسحب (أسهم/خيارات).
          Container(
            decoration: BoxDecoration(
              color: HabbaColors.creamCard,
              border: const Border(
                bottom: BorderSide(color: HabbaColors.border),
              ),
            ),
            child: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: HabbaColors.green,
              unselectedLabelColor: HabbaColors.muted,
              indicatorColor: HabbaColors.gold,
              indicatorWeight: 3,
              dividerColor: Colors.transparent,
              tabs: [
                for (final s in _tabs)
                  Tab(
                    child: Text(
                      _tabLabel(s),
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                for (final s in _tabs)
                  _OrdersTab(
                    store: widget.store,
                    filter: s,
                    onRefresh: _syncNow,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// محتوى تبويب واحد: قائمة طلبات هذه الحالة (builder كسول للتمرير السريع)
/// + حالة فارغة + تذييل زر «طلب جديد» وملاحظة الأوردرات من واتساب.
class _OrdersTab extends StatelessWidget {
  const _OrdersTab({
    required this.store,
    required this.filter,
    required this.onRefresh,
  });

  final AppStore store;
  final OrderStatus? filter;
  final Future<void> Function() onRefresh;

  List<OrderItem> get _orders => filter == null
      ? store.orders
      : store.orders.where((o) => o.status == filter).toList();

  @override
  Widget build(BuildContext context) {
    final orders = _orders;
    final showEmpty = orders.isEmpty;
    // builder كسول: لا يُبنى إلا المرئي + هامش التمرير — تمرير سريع.
    // التذييل (زر طلب جديد + ملاحظة واتساب) هو العنصر الأخير دائماً.
    return RefreshIndicator(
      color: HabbaColors.green,
      onRefresh: onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: showEmpty ? 2 : orders.length + 1,
        itemBuilder: (context, i) {
          if (showEmpty) {
            if (i == 0) {
              return store.customers.isEmpty
                  ? EmptyState(
                      icon: HugeIcons.strokeRoundedUserGroup,
                      message:
                          'لا عملاء بعد — سجّل طلباً وسيتيح النموذج إضافة عميل.',
                      ctaLabel: 'تسجيل طلب جديد',
                      onCta: () => showOrderForm(context, store),
                    )
                  : EmptyState(
                      icon: HugeIcons.strokeRoundedReceipt,
                      message: filter == null
                          ? 'لا توجد طلبات بعد — سجّل أول طلب.'
                          : 'لا توجد طلبات بهذه الحالة.',
                      ctaLabel: filter == null ? 'تسجيل طلب جديد' : null,
                      onCta: filter == null
                          ? () => showOrderForm(context, store)
                          : null,
                    );
            }
            return _footer(context);
          }
          if (i == orders.length) return _footer(context);
          return _OrderCard(store: store, order: orders[i]);
        },
      ),
    );
  }

  /// تذييل التبويب: زر «طلب جديد» + ملاحظة الأوردرات من واتساب.
  Widget _footer(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        ElevatedButton.icon(
          // زر «طلب جديد» فعّال دائماً: عند غياب العملاء يتيح النموذج
          // إضافة عميل داخله (قرار البطاقة).
          onPressed: () => showOrderForm(context, store),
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
            'وهو يقيّدها ويرفعها إلى Appwrite، والتطبيق ينزّله بالمزامنة.',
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

/// بطاقة طلب — الحقول الخمسة (مطلب حمزة):
/// اسم الزبون · الموقع (عنوان الزبون) · كم دفع · كم باقي ·
/// ووش طلبه (الوصفة + العبوة × الكمية).
/// + شريط جانبي بلون الحالة (مميز بصرياً) + إجراء حسب الحالة.
class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.store, required this.order});

  final AppStore store;
  final OrderItem order;

  static String? _nonEmpty(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  @override
  Widget build(BuildContext context) {
    final o = order;
    final c = store.customerById(o.customerId);
    final recipe = store.recipeByIdOrNull(o.recipeId);
    final pkg = store.packageByIdOrNull(o.packageId);
    final customerName = _nonEmpty(c?.name) ?? _nonEmpty(o.customerName) ?? '—';
    final customerLocation =
        _nonEmpty(c?.location) ?? _nonEmpty(o.customerLocation) ?? '—';
    final recipeName = _nonEmpty(recipe?.name) ?? '—';
    final packageName = _nonEmpty(pkg?.name) ?? '—';
    final late = orderIsLate(o);
    final statusColor = HabbaStatusTokens.statusColor(o.status, isLate: late);

    final cardBody = DecoratedBox(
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
                      // 1) اسم الزبون + الوصفة — يلتف سطرين عند الطول
                      // بدل الفيضان (أسماء الوصفات طويلة: «شوكولاتة
                      // (ميجا + بلجيكي)»).
                      Text(
                        '$customerName — $recipeName',
                        maxLines: 2,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 6),
                      // 2) الموقع (مقتطف في البطاقة — التفاصيل الكاملة في صفحة العميل).
                      Text(
                        'الموقع: $customerLocation',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: HabbaColors.muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // 5) وش طلبه: العبوة × الكمية + البيع.
                      Text(
                        '$packageName × ${o.qty} — '
                        'بيع ${fmtInt(o.sellTotal)}',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: HabbaColors.muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // 3+4) كم دفع وكم باقي له.
                      Text(
                        'دفع: ${fmtInt(o.paid)} — باقي: ${fmtInt(o.remaining)}',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: o.remaining > 0
                              ? HabbaColors.gold
                              : HabbaColors.green,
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
                      if (o.notes.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'ملاحظة: ${o.notes.trim()}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                            color: HabbaColors.gold,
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
            // إجراء حسب الحالة: جديد → تحويل إلى جاهز؛ جاهز → تأكيد
            // التوصيل؛ تم التوصيل → عرض الإيصال. + تعديل + دفعة.
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                // تعديل طلب قائم (كمية/عميل/وصفة/عبوة/حالة/ملاحظات) —
                // يشمل طلبات الواتساب المسحوبة من Appwrite.
                OutlinedButton.icon(
                  onPressed: () => showOrderForm(context, store, existing: o),
                  icon: const HugeIcon(
                    icon: HugeIcons.strokeRoundedPencilEdit01,
                    color: HabbaColors.green,
                    size: 20,
                  ),
                  label: const Text(
                    'تعديل',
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
                if (o.status == OrderStatus.newOrder)
                  ElevatedButton.icon(
                    onPressed: () {
                      store.setOrderStatus(o, OrderStatus.ready);
                      NotificationService.instance.notifyOrderStatus(
                        OrderStatus.ready,
                        _nonEmpty(c?.name) ?? _nonEmpty(o.customerName) ?? '',
                      );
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
                      store.setOrderStatus(o, OrderStatus.delivered);
                      NotificationService.instance.notifyOrderStatus(
                        OrderStatus.delivered,
                        _nonEmpty(c?.name) ?? _nonEmpty(o.customerName) ?? '',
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
                    onPressed: () => _showReceipt(context, store, o),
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
                    onPressed: () => showPaymentSheet(context, store, o),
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
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: HabbaColors.creamCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HabbaColors.border),
      ),
      // البطاقة قابلة للنقر لفتح صفحة تفاصيل العميل فقط عند وجود عميل.
      child: c == null
          ? cardBody
          : Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CustomerDetailScreen(
                        store: store,
                        customer: c,
                      ),
                    ),
                  );
                },
                child: cardBody,
              ),
            ),
    ).animate().fadeIn(duration: 300.ms);
  }

  /// إيصال الطلب: التفاصيل + الدفعات المسجلة.
  void _showReceipt(BuildContext context, AppStore store, OrderItem o) {
    final c = store.customerById(o.customerId);
    final customerName = _nonEmpty(c?.name) ?? _nonEmpty(o.customerName) ?? '—';
    final recipeName =
        _nonEmpty(store.recipeByIdOrNull(o.recipeId)?.name) ?? '—';
    final packageName =
        _nonEmpty(store.packageByIdOrNull(o.packageId)?.name) ?? '—';
    final payments =
        store.payments.where((p) => p.orderId == o.id).toList();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: HabbaColors.creamCard,
        title: Text(
          'إيصال — $customerName',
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
              '$recipeName — $packageName × ${o.qty}',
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
}