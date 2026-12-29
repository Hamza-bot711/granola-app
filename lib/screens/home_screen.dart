// الرئيسية — لوحة تحكم KPI (موكأب f1 المعتمد):
// 4 بطاقات KPI + شبكة إجراءات سريعة + تغذية تنبيهات + عرض تسويقي
// + شبكة خدمات بأيقونات (تحل محل أزرار chips).
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hugeicons/hugeicons.dart';

import '../calculator.dart';
import '../forms.dart';
import '../product_images.dart';
import '../store.dart';
import '../theme.dart';
import 'common.dart';

class HomeScreen extends StatelessWidget {
  final AppStore store;
  final ValueChanged<int> onNavigate;
  const HomeScreen({super.key, required this.store, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final rems = store.reminders();
    final paidCount = store.orders
        .where((o) => o.remaining <= 0)
        .length;
    final dueCount = store.orders
        .where((o) => o.remaining > 0)
        .map((o) => o.customerId)
        .toSet()
        .length;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      children: [
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.asset(
              'assets/logo-habba-only.png',
              height: 72,
              width: 200,
              fit: BoxFit.contain,
              cacheWidth: 600, // 3× — فك ترميز أصغر عند التمرير.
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
        const SizedBox(height: 2),
        const Text(
          'سناك صحي خالٍ من المضافات',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 13,
            fontWeight: FontWeight.w600, // نص جسم — w600
            color: HabbaColors.muted,
          ),
        ),
        const SizedBox(height: 12),

        // ---- لوحة KPI 2×2 (موكأب f1) ----
        // mainAxisExtent بدل childAspectRatio: ارتفاع ثابت يستوعب المحتوى
        // (أيقونة 44 + ثلاثة أسطر نص + الحشو) فلا يُقصّ السطر الوصفي أو
        // القيمة — ملاحظة حمزة: «0 ر.ي» كانت مبتورة عند الحافة السفلية.
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          mainAxisExtent: 110,
          children: [
            KpiCard(
              icon: HugeIcons.strokeRoundedTrendingUp,
              label: 'المبيعات',
              value: '${fmtInt(store.totalSales)} ر.ي',
              sublabel: '${store.orders.length} طلب مسجّل',
              color: HabbaColors.green,
            ).stagger(0),
            KpiCard(
              icon: HugeIcons.strokeRoundedWallet01,
              label: 'المدفوع',
              value: '${fmtInt(store.totalPaid)} ر.ي',
              sublabel: '$paidCount طلبات مسدّدة',
              color: HabbaColors.green,
            ).stagger(1),
            KpiCard(
              icon: HugeIcons.strokeRoundedAlertCircle,
              label: 'الباقي على العملاء',
              value: '${fmtInt(store.totalRemaining)} ر.ي',
              sublabel: '$dueCount عملاء عليهم رصيد',
              color: HabbaColors.gold, // ذهبي = يحتاج انتباه
            ).stagger(2),
            KpiCard(
              icon: HugeIcons.strokeRoundedProfit,
              label: 'الربح الصافي',
              value: '${fmtInt(store.totalProfit)} ر.ي',
              sublabel: 'تقديري من التكاليف',
              color: HabbaColors.green,
            ).stagger(3),
          ],
        ),
        const SizedBox(height: 12),

        // ---- شبكة إجراءات سريعة (موكأب f1) ----
        Row(
          children: [
            Expanded(
              child: _QuickAction(
                icon: HugeIcons.strokeRoundedShoppingBag01,
                label: 'طلب جديد',
                color: HabbaColors.gold,
                filled: true,
                onTap: () => showOrderForm(context, store),
              ).pulseCta(),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickAction(
                icon: HugeIcons.strokeRoundedUserGroup,
                label: 'عميل جديد',
                onTap: () => onNavigate(4),
              ).stagger(4),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickAction(
                icon: HugeIcons.strokeRoundedInvoice,
                label: 'تسجيل فاتورة',
                onTap: () => showInvoiceForm(context, store),
              ).stagger(5),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickAction(
                icon: HugeIcons.strokeRoundedCalculator01,
                label: 'الحاسبة',
                onTap: () => onNavigate(1),
              ).stagger(6),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // ---- تغذية التنبيهات ----
        if (rems.isNotEmpty) ...[
          Row(
            children: [
              const HugeIcon(
                icon: HugeIcons.strokeRoundedBellRing,
                color: HabbaColors.gold,
                size: 22,
              ),
              const SizedBox(width: 8),
              const Text(
                'التنبيهات',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: HabbaColors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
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
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ).stagger(7),
          ),
          const SizedBox(height: 4),
        ],

        // ---- بطاقة العرض التسويقي (موكأب f1) ----
        _MarketingCard(store: store).animate().fadeIn(duration: 400.ms, delay: 500.ms),
        const SizedBox(height: 12),

        // ---- شبكة الخدمات بأيقونات (موكأب f1) ----
        const Text(
          'كل الخدمات',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: HabbaColors.green,
          ),
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          // ارتفاع ثابت يستوعب الأيقونة (46) + المسافة (8) + التسمية
          // (13px) + الحشو — بلا قصّ من الأسفل (ملاحظة اللقطات).
          mainAxisExtent: 122,
          children: [
            ServiceTile(
              icon: HugeIcons.strokeRoundedCalculator01,
              label: 'الحاسبة',
              onTap: () => onNavigate(1),
            ).stagger(8),
            ServiceTile(
              icon: HugeIcons.strokeRoundedCookingPot,
              label: 'الوصفات',
              onTap: () => onNavigate(2),
            ).stagger(9),
            ServiceTile(
              icon: HugeIcons.strokeRoundedPackage01,
              label: 'العبوات',
              onTap: () => onNavigate(3),
            ).stagger(10),
            ServiceTile(
              icon: HugeIcons.strokeRoundedUserGroup,
              label: 'العملاء',
              onTap: () => onNavigate(4),
            ).stagger(11),
            ServiceTile(
              icon: HugeIcons.strokeRoundedReceipt,
              label: 'الطلبات',
              onTap: () => onNavigate(5),
            ).stagger(12),
            ServiceTile(
              icon: HugeIcons.strokeRoundedWarehouse,
              label: 'المخزون',
              onTap: () => onNavigate(6),
            ).stagger(13),
            ServiceTile(
              icon: HugeIcons.strokeRoundedBarChart,
              label: 'التقارير',
              onTap: () => onNavigate(7),
            ).stagger(14),
            ServiceTile(
              icon: HugeIcons.strokeRoundedSettings01,
              label: 'الإعدادات',
              onTap: () => onNavigate(8),
            ).stagger(15),
          ],
        ),
      ],
    );
  }
}

/// إجراء سريع — زر أيقونة + اسم.
class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = HabbaColors.green,
    this.filled = false,
  });

  final List<List<dynamic>> icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: filled ? color : HabbaColors.creamCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: filled ? color : HabbaColors.border,
          ),
        ),
        child: Column(
          children: [
            HugeIcon(icon: icon, color: filled ? Colors.white : color, size: 24),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: filled ? Colors.white : HabbaColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// بطاقة العرض التسويقي: صورة منتج محلية + «4 نكهات + 4 كوكيز — 7,000»
/// + ملاحظة المراجعة + زر اطلب الآن (موكأب f1).
class _MarketingCard extends StatelessWidget {
  const _MarketingCard({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final imgStore = ProductImageStore.instance;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: HabbaColors.gold, width: 1.5),
        color: HabbaColors.creamCard,
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: 86,
              height: 86,
              child: imgStore.imageFor(
                ProductImageStore.heroKey,
                Image.asset(
                  'assets/hero-packs.jpg',
                  width: 86,
                  height: 86,
                  fit: BoxFit.cover,
                  cacheWidth: 258, // 3× — فك ترميز أصغر عند التمرير.
                  errorBuilder: (c, e, s) => Container(
                    color: HabbaColors.cream,
                    alignment: Alignment.center,
                    child: const HugeIcon(
                      icon: HugeIcons.strokeRoundedCookie,
                      color: HabbaColors.gold,
                      size: 40,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // سطران مقصودان بدل التفاف عشوائي: «ر.ي» كانت تهبط
                // سطراً لوحدها في لقطة حمزة — السعر الآن سطر ذهبي مستقل.
                const Text(
                  '4 نكهات + 4 كوكيز',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: HabbaColors.green,
                  ),
                ),
                const Text(
                  '7,000 ر.ي',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: HabbaColors.gold,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'عرض تسويقي — راجعه قبل التثبيت كعرض دائم.',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: HabbaColors.muted,
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ElevatedButton.icon(
                    onPressed: () => showOrderForm(context, store),
                    icon: const HugeIcon(
                      icon: HugeIcons.strokeRoundedShoppingBag01,
                      color: HabbaColors.green,
                      size: 20,
                    ),
                    label: const Text(
                      'اطلب الآن',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}