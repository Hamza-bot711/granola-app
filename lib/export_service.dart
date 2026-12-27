// التصدير الحقيقي — ملف PDF (حزمة pdf) + ملف CSV متوافق مع Excel،
// كلاهما عبر ورقة المشاركة (share_plus) بدل «النسخ إلى الحافظة».
// النسخ إلى الحافظة يبقى خياراً ثانوياً (يُستدعى من الشاشات مباشرة).
//
// الخط في PDF: Cairo مضمّن كأصل (assets/fonts/Cairo-Bold.ttf) حتى يُشكَّل
// النص العربي في الملف الناتج — pdf يدعم التشكيل (arabic.dart) والبداي (bidi).

import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
// XFile يأتي من share_plus (يعيد تصدير cross_file).
import 'package:share_plus/share_plus.dart';

import 'calculator.dart';
import 'models.dart';
import 'store.dart';

class ExportService {
  ExportService._();

  /// يكتب ملف PDF للتقرير عبر share_plus — يفتح ورقة المشاركة الحقيقية
  /// (حفظ / طباعة / إرسال). يرجع null عند الفشل (لا يكسر الواجهة).
  static Future<XFile?> sharePdf(AppStore store) async {
    try {
      final fontData = await rootBundle.load('assets/fonts/Cairo-Bold.ttf');
      final font = pw.Font.ttf(fontData);
      final doc = pw.Document(theme: pw.ThemeData.withFont(base: font));

      final orders = store.orders;
      final rows = orders.map((o) {
        final c = store.customerById(o.customerId);
        final r = store.recipeById(o.recipeId);
        final p = store.packageById(o.packageId);
        return [
          _date(o.createdAt),
          c?.name ?? '—',
          r.name,
          p.name,
          '${o.qty}',
          fmtInt(o.sellTotal),
          fmtInt(o.paid),
          fmtInt(o.remaining),
          o.status.label,
        ];
      }).toList();

      final summary = <pw.Widget>[
        pw.Text(
          'تقرير حَبّة',
          style: pw.TextStyle(fontSize: 22, color: PdfColors.green800),
        ),
        pw.SizedBox(height: 8),
        _kvRow('إجمالي المبيعات', '${fmtInt(store.totalSales)} ر.ي'),
        _kvRow('إجمالي المدفوع', '${fmtInt(store.totalPaid)} ر.ي'),
        _kvRow('إجمالي الباقي على العملاء', '${fmtInt(store.totalRemaining)} ر.ي'),
        _kvRow('الربح الصافي التقديري', '${fmtInt(store.totalProfit)} ر.ي'),
        _kvRow('عدد الطلبات', '${orders.length}'),
        _kvRow('عدد العملاء', '${store.customers.length}'),
        pw.SizedBox(height: 12),
      ];

      final table = orders.isEmpty
          ? [
              pw.Text('لا توجد طلبات بعد.',
                  textDirection: pw.TextDirection.rtl),
            ]
          : [
              pw.Table.fromTextArray(
                headers: const [
                  'التاريخ',
                  'العميل',
                  'الوصفة',
                  'العبوة',
                  'كمية',
                  'البيع',
                  'المدفوع',
                  'الباقي',
                  'الحالة',
                ],
                data: rows,
                tableDirection: pw.TextDirection.rtl,
                headerDirection: pw.TextDirection.rtl,
                headerDecoration: const pw.BoxDecoration(
                  color: PdfColors.green50,
                ),
                cellAlignment: pw.Alignment.center,
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
            ];

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          textDirection: pw.TextDirection.rtl,
          build: (ctx) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [...summary, ...table],
          ),
        ),
      );

      final bytes = await doc.save();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/habba-report.pdf');
      await file.writeAsBytes(bytes, flush: true);
      return XFile(file.path, mimeType: 'application/pdf');
    } catch (_) {
      return null;
    }
  }

  /// يكتب ملف CSV متوافقاً مع Excel (BOM UTF-8 حتى يُقرأ العربي صحيحاً)
  /// عبر share_plus. يرجع null عند الفشل.
  static Future<XFile?> shareCsv(AppStore store) async {
    try {
      final content = store.exportOrdersCsv();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/habba-orders.csv');
      // BOM = *** Excel العربي يظهر سليماً.
      await file.writeAsString('\uFEFF$content', flush: true);
      return XFile(file.path, mimeType: 'text/csv');
    } catch (_) {
      return null;
    }
  }

  /// يفتح ورقة المشاركة الحقيقية للملف.
  static Future<void> share(XFile file) =>
      SharePlus.instance.share(ShareParams(files: [file]));

  static pw.Widget _kvRow(String label, String value) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 3),
    child: pw.Row(
      children: [
        pw.Expanded(child: pw.Text(label)),
        pw.Text(value),
      ],
    ),
  );

  static String _date(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}