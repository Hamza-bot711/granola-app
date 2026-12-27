// التقارير — تصدير حقيقي: ملف PDF (حزمة pdf) + ملف CSV متوافق مع Excel،
// كلاهما عبر ورقة المشاركة (share_plus). النسخ إلى الحافظة خيار ثانوي.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:lottie/lottie.dart';

import '../calculator.dart';
import '../export_service.dart';
import '../store.dart';
import '../theme.dart';
import 'common.dart';

class ReportsScreen extends StatelessWidget {
  final AppStore store;
  const ReportsScreen({super.key, required this.store});

  Future<void> _sharePdf(BuildContext context) async {
    final file = await ExportService.sharePdf(store);
    if (file == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'تعذّر إنشاء ملف PDF',
              style: TextStyle(fontFamily: 'Cairo'),
            ),
          ),
        );
      }
      return;
    }
    await ExportService.share(file);
  }

  Future<void> _shareCsv(BuildContext context) async {
    final file = await ExportService.shareCsv(store);
    if (file == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'تعذّر إنشاء ملف CSV',
              style: TextStyle(fontFamily: 'Cairo'),
            ),
          ),
        );
      }
      return;
    }
    await ExportService.share(file);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionTitle('التقارير — الرصيد والربح'),
        HabbaCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              infoRow('إجمالي المبيعات', '${fmtInt(store.totalSales)} ريال'),
              infoRow('المدفوع', '${fmtInt(store.totalPaid)} ريال'),
              infoRow(
                'الباقي على العملاء',
                '${fmtInt(store.totalRemaining)} ريال',
              ),
              infoRow(
                'الربح الصافي التقديري',
                '${fmtInt(store.totalProfit)} ريال',
              ),
              infoRow('عدد الطلبات', '${store.orders.length}'),
              infoRow('عدد العملاء', '${store.customers.length}'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        sectionTitle('تصدير حقيقي — ملفات تُشارك'),
        const Text(
          'ملف PDF للتقرير وملف CSV لـ Excel — يفتحان عبر ورقة المشاركة '
          '(حفظ / طباعة / إرسال).',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w600,
            color: HabbaColors.muted,
          ),
        ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          onPressed: () => _sharePdf(context),
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedFileText,
            color: HabbaColors.green,
            size: 22,
          ),
          label: const Text(
            'تصدير PDF',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: () => _shareCsv(context),
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedTable,
            color: HabbaColors.green,
            size: 22,
          ),
          label: const Text(
            'تصدير Excel (CSV)',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 12),
        sectionTitle('خيارات ثانوية — نسخ إلى الحافظة'),
        OutlinedButton.icon(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: store.exportOrdersCsv()));
            showDialog<void>(
              context: context,
              builder: (c) => AlertDialog(
                backgroundColor: HabbaColors.creamCard,
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Lottie.asset(
                      'assets/lottie/success.json',
                      width: 140,
                      height: 140,
                      repeat: false,
                    ),
                    const Text(
                      'تم نسخ تقرير CSV — الصقه في Excel',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedCopy,
            color: HabbaColors.gold,
            size: 20,
          ),
          label: const Text(
            'نسخ تقرير CSV (لـ Excel)',
            style: TextStyle(fontFamily: 'Cairo'),
          ),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: HabbaColors.border),
            foregroundColor: HabbaColors.green,
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () {
            Clipboard.setData(
              ClipboardData(text: store.exportReportText()),
            );
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'تم نسخ التقرير النصي — جاهز للطباعة',
                  style: TextStyle(fontFamily: 'Cairo'),
                ),
              ),
            );
          },
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedCopy,
            color: HabbaColors.gold,
            size: 20,
          ),
          label: const Text(
            'نسخ التقرير النصي',
            style: TextStyle(fontFamily: 'Cairo'),
          ),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: HabbaColors.border),
            foregroundColor: HabbaColors.green,
          ),
        ),
      ],
    );
  }
}