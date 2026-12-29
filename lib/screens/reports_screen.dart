// التقارير = الملخص النهائي لصاحب المشروع (حَبّة C3، موكأب f8 المعتمد):
// - فلاتر زمنية (اليوم / الأسبوع / الشهر) — كل الأرقام تتبع الفلتر.
// - 4 بطاقات KPI (مبيعات، ربح صافي، باقي على العملاء، طلبات) — كل بطاقة
//   قابلة للنقر وتفتح شاشة مصدر الرقم في التطبيق (لا أرقام معزولة).
// - رسم أعمدة «المبيعات مقابل التكاليف» لآخر 4 أسابيع (بدون حزمة رسوم —
//   أعمدة Flutter خالصة، هوية كريمي/أخضر/ذهبي).
// - ربحية كل وصفة/عبوة داخل الفترة (نسب + أرقام).
// - التسليمات (مُسلَّمة/متبقية) + متابعة المدفوعات + الأصناف تحت الحد الأدنى.
// - تصدير حقيقي: PDF (حزمة pdf) + Excel .xlsx (حزمة excel) عبر ورقة
//   المشاركة — حفظ/طباعة/إرسال، لا نسخ للحافظة.
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../calculator.dart';
import '../export_service.dart';
import '../report_period.dart';
import '../store.dart';
import '../theme.dart';
import 'common.dart';

class ReportsScreen extends StatefulWidget {
  final AppStore store;

  /// فتح شاشة مصدر رقم معيّن (فهرس pages في main.dart).
  final ValueChanged<int>? onNavigate;

  const ReportsScreen({super.key, required this.store, this.onNavigate});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  ReportPeriod _period = ReportPeriod.month; // الموكأب: الشهر مفعّل افتراضياً.

  @override
  Widget build(BuildContext context) {
    final report = buildPeriodReport(widget.store, _period);
    final summary = OwnerSummary.fromStore(widget.store);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ---- فلاتر الفترة (موكأب f8) ----
        _PeriodFilter(
          selected: _period,
          onChanged: (p) => setState(() => _period = p),
        ),

        // ---- بطاقات KPI — كل رقم مربوط بمصدره (نقر = شاشة المصدر) ----
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          // ارتفاع ثابت يستوعب الأيقونة + ثلاثة أسطر نص (نفس سبب لوحة
          // الرئيسية — الـaspect القديم كان يقصّ السطر الوصفي).
          mainAxisExtent: 106,
          children: [
            _KpiTile(
              icon: HugeIcons.strokeRoundedTrendingUp,
              label: 'المبيعات (${_period.label})',
              value: '${fmtInt(report.totalSales)} ر.ي',
              sublabel: '${report.orders.length} طلب في الفترة',
              onTap: () => widget.onNavigate?.call(5), // شاشة الطلبات.
            ).stagger(0),
            _KpiTile(
              icon: HugeIcons.strokeRoundedProfit,
              label: 'ربح صافي (${_period.label})',
              value: '${fmtInt(report.totalProfit)} ر.ي',
              sublabel: 'تقديري من الحاسبة',
              color: HabbaColors.green,
              onTap: () => widget.onNavigate?.call(1), // الحاسبة = مصدر الربح.
            ).stagger(1),
            _KpiTile(
              icon: HugeIcons.strokeRoundedWallet01,
              label: 'باقي على العملاء',
              value: '${fmtInt(summary.totalRemaining)} ر.ي',
              sublabel: '${summary.customersWithBalance} عملاء عليهم رصيد',
              color: HabbaColors.gold, // ذهبي = يحتاج انتباهاً.
              onTap: () => widget.onNavigate?.call(4), // شاشة العملاء.
            ).stagger(2),
            _KpiTile(
              icon: HugeIcons.strokeRoundedTruck,
              label: 'التسليمات',
              value: '${report.deliveredCount} مُسلَّمة',
              sublabel: '${report.pendingCount} متبقية ضمن الفترة',
              onTap: () => widget.onNavigate?.call(5), // شاشة الطلبات.
            ).stagger(3),
          ],
        ),
        const SizedBox(height: 14),

        // ---- رسم المبيعات مقابل التكاليف — أسبوعياً (موكأب f8) ----
        _WeeklyChart(store: widget.store).stagger(4),
        const SizedBox(height: 14),

        // ---- ربحية الوصفات ----
        if (report.byRecipe.isNotEmpty) ...[
          sectionTitle('ربحية الوصفات — ${_period.label}'),
          HabbaCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: report.byRecipe
                  .map((a) => _AggRowTile(
                        title: a.name,
                        qty: a.qty,
                        sales: a.sales,
                        profit: a.profit,
                      ))
                  .toList(),
            ),
          ).stagger(5),
          const SizedBox(height: 14),
        ],

        // ---- ربحية العبوات ----
        if (report.byPackage.isNotEmpty) ...[
          sectionTitle('ربحية العبوات — ${_period.label}'),
          HabbaCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: report.byPackage
                  .map((a) => _AggRowTile(
                        title: a.name,
                        qty: a.qty,
                        sales: a.sales,
                        profit: a.profit,
                      ))
                  .toList(),
            ),
          ).stagger(6),
          const SizedBox(height: 14),
        ],

        // ---- متابعة المدفوعات ----
        sectionTitle('متابعة المدفوعات'),
        HabbaCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              infoRow(
                'مسدَّد ضمن الفترة',
                '${fmtInt(report.totalPaid)} ريال',
              ),
              infoRow('طلبات مسدّدة بالكامل', '${summary.paidOrdersCount}'),
              infoRow('طلبات عليها باقي', '${summary.unpaidOrdersCount}'),
              if (report.paymentsInPeriod.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'لا مدفوعات مسجّلة ضمن هذه الفترة.',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      color: HabbaColors.muted,
                    ),
                  ),
                )
              else
                ...report.paymentsInPeriod.take(5).map(
                      (p) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: infoRow(
                          '${_date(p.date)} — ${p.method}',
                          '${fmtInt(p.amount)} ريال',
                        ),
                      ),
                    ),
            ],
          ),
        ).stagger(7),
        const SizedBox(height: 14),

        // ---- الأصناف تحت الحد الأدنى ----
        if (summary.lowStockItems.isNotEmpty) ...[
          sectionTitle('أصناف تحت الحد الأدنى'),
          HabbaWhiteCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: summary.lowStockItems
                  .map(
                    (i) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: infoRow(
                        i.name,
                        '${fmt(i.stock, 0)} ${i.unit} (الحد ${fmt(i.minStock, 0)})',
                      ),
                    ),
                  )
                  .toList(),
            ),
          ).stagger(8),
          const SizedBox(height: 14),
        ],

        // ---- تصدير حقيقي (موكأب f8) ----
        sectionTitle('تصدير حقيقي — ${_period.label}'),
        const Text(
          'ملف PDF وتقرير Excel (.xlsx) — ملف حقيقي يفتح عبر ورقة '
          'المشاركة (حفظ / طباعة / إرسال).',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w600,
            color: HabbaColors.muted,
          ),
        ),
        const SizedBox(height: 10),
        _ExportButton(
          icon: HugeIcons.strokeRoundedFileText,
          label: 'تصدير PDF',
          onPressed: () => _exportPdf(report),
        ),
        const SizedBox(height: 8),
        _ExportButton(
          icon: HugeIcons.strokeRoundedTable,
          label: 'تصدير Excel (xlsx)',
          onPressed: () => _exportExcel(report),
        ),
      ],
    );
  }

  Future<void> _exportPdf(PeriodReport report) async {
    final file = await ExportService.sharePdf(widget.store, report: report);
    if (file == null) {
      _snack('تعذّر إنشاء ملف PDF');
      return;
    }
    await ExportService.share(file);
  }

  Future<void> _exportExcel(PeriodReport report) async {
    final file = await ExportService.writeXlsxFile(
      widget.store,
      report: report,
    );
    if (file == null) {
      _snack('تعذّر إنشاء ملف Excel');
      return;
    }
    await ExportService.share(file);
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg, style: const TextStyle(fontFamily: 'Cairo'))),
    );
  }

  static String _date(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// فلاتر الفترة (موكأب f8): اليوم / الأسبوع / الشهر — المرّة خضراء داكنة.
class _PeriodFilter extends StatelessWidget {
  final ReportPeriod selected;
  final ValueChanged<ReportPeriod> onChanged;
  const _PeriodFilter({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: ReportPeriod.values.map((p) {
        final active = p == selected;
        return Padding(
          padding: const EdgeInsets.only(left: 8),
          child: ChoiceChip(
            selected: active,
            onSelected: (_) => onChanged(p),
            label: Text(p.label),
            labelStyle: TextStyle(
              fontFamily: 'Cairo',
              fontWeight: FontWeight.w800,
              color: active ? Colors.white : HabbaColors.green,
            ),
            selectedColor: HabbaColors.green,
            backgroundColor: HabbaColors.creamCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: HabbaColors.border),
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// بطاقة KPI قابلة للنقر — كل رقم يفتح شاشة مصدره.
class _KpiTile extends StatelessWidget {
  final List<List<dynamic>> icon;
  final String label;
  final String value;
  final String sublabel;
  final Color color;
  final VoidCallback? onTap;
  const _KpiTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.sublabel,
    this.color = HabbaColors.green,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: HabbaCard(
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(13),
              ),
              child: HugeIcon(icon: icon, color: color, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                      color: HabbaColors.muted,
                    ),
                  ),
                  // FittedBox — نفس معالجة KpiCard: القيمة الطويلة تتقلّص
                  // بدل الالتفاف سطرين والفيضان العمودي.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      value,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 17,
                        height: 1.3,
                        fontWeight: FontWeight.w900,
                        color: color,
                      ),
                    ),
                  ),
                  Text(
                    sublabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 10.5,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                      color: HabbaColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// صف ربحية (وصفة/عبوة): اسم + كمية + مبيعات + ربح.
class _AggRowTile extends StatelessWidget {
  final String title;
  final int qty;
  final double sales;
  final double profit;
  const _AggRowTile({
    required this.title,
    required this.qty,
    required this.sales,
    required this.profit,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '$qty وحدة — مبيعات ${fmtInt(sales)}',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: HabbaColors.muted,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${fmtInt(profit)} ر.ي',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: profit >= 0 ? HabbaColors.green : const Color(0xFFB3261E),
            ),
          ),
        ],
      ),
    );
  }
}

/// رسم أعمدة مزدوج: المبيعات (أخضر) مقابل التكاليف (ذهبي) لآخر 4 أسابيع
/// (موكأب f8). أعمدة Flutter خالصة — بلا حزمة رسوم إضافية.
class _WeeklyChart extends StatelessWidget {
  final AppStore store;
  const _WeeklyChart({required this.store});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final weeks = <_WeekBar>[];
    for (var w = 3; w >= 0; w--) {
      final start = now.subtract(Duration(days: w * 7 + now.weekday - 1));
      final weekStart = DateTime(start.year, start.month, start.day)
          .subtract(Duration(days: start.weekday - DateTime.monday));
      final weekEnd = weekStart.add(const Duration(days: 7));
      final inWeek = store.orders
          .where((o) => !o.createdAt.isBefore(weekStart) && o.createdAt.isBefore(weekEnd))
          .toList();
      final sales = inWeek.fold(0.0, (s, o) => s + o.sellTotal);
      final profit = inWeek.fold(0.0, (s, o) => s + orderProfit(store, o));
      final costs = (sales - profit).clamp(0.0, double.infinity);
      weeks.add(_WeekBar('أسبوع ${4 - w}', sales, costs));
    }
    final maxVal = weeks
        .map((w) => w.sales > w.costs ? w.sales : w.costs)
        .fold(0.0, (a, b) => a > b ? a : b);
    final safeMax = maxVal <= 0 ? 1.0 : maxVal;

    return HabbaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'المبيعات مقابل التكاليف — أسبوعياً',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: HabbaColors.green,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 150,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: weeks.map((w) {
                final sh = (w.sales / safeMax * 110).clamp(2.0, 110.0);
                final ch = (w.costs / safeMax * 110).clamp(2.0, 110.0);
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _Bar(h: sh, color: HabbaColors.green),
                          const SizedBox(width: 4),
                          _Bar(h: ch, color: HabbaColors.gold),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        w.label,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: HabbaColors.muted,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _LegendBox(color: HabbaColors.green, label: 'مبيعات'),
              const SizedBox(width: 14),
              _LegendBox(color: HabbaColors.gold, label: 'تكاليف'),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeekBar {
  const _WeekBar(this.label, this.sales, this.costs);
  final String label;
  final double sales;
  final double costs;
}

class _Bar extends StatelessWidget {
  final double h;
  final Color color;
  const _Bar({required this.h, required this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: h,
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
      ),
    );
  }
}

class _LegendBox extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendBox({required this.color, required this.label});
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: HabbaColors.muted,
          ),
        ),
      ],
    );
  }
}

/// زر تصدير بإطار ذهبي (موكأب f8).
class _ExportButton extends StatelessWidget {
  final List<List<dynamic>> icon;
  final String label;
  final VoidCallback onPressed;
  const _ExportButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: HugeIcon(icon: icon, color: HabbaColors.green, size: 22),
        label: Text(
          label,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w800,
            color: HabbaColors.green,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: HabbaColors.gold, width: 1.4),
          padding: const EdgeInsets.symmetric(vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}