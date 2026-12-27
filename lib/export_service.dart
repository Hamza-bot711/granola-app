// التصدير الحقيقي — حَبّة C3:
// - PDF: حزمة pdf، خط Cairo مضمّن، تقرير حسب الفترة (ملخص + ربحية وصفة/عبوة
//   + جدول الطلبات).
// - Excel: حزمة excel المجانية → ملف .xlsx حقيقي (وليس CSV) يفتح في Excel
//   وGoogle Sheets على الهاتف.
// - كلاهما عبر ورقة المشاركة (share_plus): حفظ / طباعة / إرسال — لا نسخ حافظة.
//
// الدوال النقية (buildPdfBytes / buildXlsxBytes / writeXlsxFile) مفصولة عن
// ورقة المشاركة حتى تُختبر: «ملف يُكتب فعلاً» = اختبار مستقل.

import 'dart:io';
import 'dart:typed_data';

import 'package:excel/excel.dart' as xl;
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
// XFile يأتي من share_plus (يعيد تصدير cross_file).
import 'package:share_plus/share_plus.dart';

import 'calculator.dart';
import 'models.dart';
import 'report_period.dart';
import 'store.dart';

class ExportService {
  ExportService._();

  /// يبني بايتات ملف PDF (خط Cairo من الأصول). [report] = تقرير الفترة؛
  /// إن غاب يُصدَّر التقرير الشامل. يرجع null عند الفشل (لا يكسر الواجهة).
  static Future<Uint8List?> buildPdfBytes(AppStore store, {PeriodReport? report}) async {
    try {
      final fontData = await rootBundle.load('assets/fonts/Cairo-Bold.ttf');
      final font = pw.Font.ttf(fontData);
      final doc = pw.Document(theme: pw.ThemeData.withFont(base: font));

      final periodLabel = report?.period.label ?? 'الكل';
      final orders = report?.orders ?? store.orders;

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
          report == null ? 'تقرير حَبّة — شامل' : 'تقرير حَبّة — فترة: $periodLabel',
          style: pw.TextStyle(fontSize: 22, color: PdfColors.green800),
        ),
        pw.SizedBox(height: 8),
        _kvRow('إجمالي المبيعات', '${fmtInt(_salesOf(orders))} ر.ي'),
        _kvRow('المدفوع', '${fmtInt(_paidOf(orders))} ر.ي'),
        _kvRow('الباقي على العملاء', '${fmtInt(_remainingOf(orders))} ر.ي'),
        _kvRow('الربح الصافي التقديري', '${fmtInt(_profitOf(store, orders))} ر.ي'),
        if (report != null) ...[
          _kvRow('طلبات مسلَّمة', '${report.deliveredCount}'),
          _kvRow('طلبات متبقية', '${report.pendingCount}'),
        ],
        _kvRow('عدد الطلبات', '${orders.length}'),
        _kvRow('عدد العملاء', '${store.customers.length}'),
        pw.SizedBox(height: 12),
      ];

      // ربحية الوصفات والعبوات (تقرير الفترة فقط — عند التصدير الشامل
      // تُترك الجدولة للأرقام الإجمالية أعلاه).
      final aggWidgets = <pw.Widget>[];
      if (report != null) {
        if (report.byRecipe.isNotEmpty) {
          aggWidgets.add(_aggTable('ربحية الوصفات', report.byRecipe));
        }
        if (report.byPackage.isNotEmpty) {
          aggWidgets.add(_aggTable('ربحية العبوات', report.byPackage));
        }
      }

      final table = orders.isEmpty
          ? [
              pw.Text('لا توجد طلبات في هذه الفترة.',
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
            children: [...summary, ...aggWidgets, ...table],
          ),
        ),
      );

      return await doc.save();
    } catch (_) {
      return null;
    }
  }

  /// يكتب ملف PDF عبر share_plus — يفتح ورقة المشاركة الحقيقية.
  static Future<XFile?> sharePdf(AppStore store, {PeriodReport? report}) async {
    try {
      final bytes = await buildPdfBytes(store, report: report);
      if (bytes == null) return null;
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/habba-report.pdf');
      await file.writeAsBytes(bytes, flush: true);
      return XFile(file.path, mimeType: 'application/pdf');
    } catch (_) {
      return null;
    }
  }

  /// يبني ملف .xlsx حقيقي (حزمة excel المجانية) — بايتات نقية قابلة للاختبار.
  static Uint8List? buildXlsxBytes(AppStore store, {PeriodReport? report}) {
    try {
      final excel = xl.Excel.createExcel();
      final sheet = excel.getDefaultSheet() ?? 'Sheet1';

      final periodLabel = report?.period.label ?? 'الكل';
      final orders = report?.orders ?? store.orders;

      var r = 0;
      void row(List<xl.CellValue> cells) {
        for (var c = 0; c < cells.length; c++) {
          excel.updateCell(
            sheet,
            xl.CellIndex.indexByColumnRow(columnIndex: c, rowIndex: r),
            cells[c],
          );
        }
        r++;
      }

      void text(String v) => row([xl.TextCellValue(v)]);
      void kv(String label, num value) => row([
        xl.TextCellValue(label),
        xl.DoubleCellValue(value.toDouble()),
      ]);

      // --- ورقة الملخص ---
      text(report == null ? 'تقرير حَبّة — شامل' : 'تقرير حَبّة — فترة: $periodLabel');
      kv('إجمالي المبيعات', _salesOf(orders));
      kv('المدفوع', _paidOf(orders));
      kv('الباقي على العملاء', _remainingOf(orders));
      kv('الربح الصافي التقديري', _profitOf(store, orders));
      if (report != null) {
        kv('طلبات مسلَّمة', report.deliveredCount);
        kv('طلبات متبقية', report.pendingCount);
      }
      kv('عدد الطلبات', orders.length);
      kv('عدد العملاء', store.customers.length);
      r++;

      // --- ربحية الوصفات ---
      if (report != null && report.byRecipe.isNotEmpty) {
        text('ربحية الوصفات');
        row([
          xl.TextCellValue('الوصفة'),
          xl.TextCellValue('الكمية'),
          xl.TextCellValue('المبيعات'),
          xl.TextCellValue('الربح'),
        ]);
        for (final a in report.byRecipe) {
          row([
            xl.TextCellValue(a.name),
            xl.IntCellValue(a.qty),
            xl.DoubleCellValue(a.sales),
            xl.DoubleCellValue(a.profit),
          ]);
        }
        r++;
      }

      // --- ربحية العبوات ---
      if (report != null && report.byPackage.isNotEmpty) {
        text('ربحية العبوات');
        row([
          xl.TextCellValue('العبوة'),
          xl.TextCellValue('الكمية'),
          xl.TextCellValue('المبيعات'),
          xl.TextCellValue('الربح'),
        ]);
        for (final a in report.byPackage) {
          row([
            xl.TextCellValue(a.name),
            xl.IntCellValue(a.qty),
            xl.DoubleCellValue(a.sales),
            xl.DoubleCellValue(a.profit),
          ]);
        }
        r++;
      }

      // --- جدول الطلبات ---
      text('الطلبات');
      row([
        xl.TextCellValue('التاريخ'),
        xl.TextCellValue('العميل'),
        xl.TextCellValue('الوصفة'),
        xl.TextCellValue('العبوة'),
        xl.TextCellValue('الكمية'),
        xl.TextCellValue('البيع'),
        xl.TextCellValue('المدفوع'),
        xl.TextCellValue('الباقي'),
        xl.TextCellValue('الحالة'),
      ]);
      for (final o in orders) {
        final c = store.customerById(o.customerId);
        row([
          xl.TextCellValue(_date(o.createdAt)),
          xl.TextCellValue(c?.name ?? '—'),
          xl.TextCellValue(store.recipeById(o.recipeId).name),
          xl.TextCellValue(store.packageById(o.packageId).name),
          xl.IntCellValue(o.qty),
          xl.DoubleCellValue(o.sellTotal),
          xl.DoubleCellValue(o.paid),
          xl.DoubleCellValue(o.remaining),
          xl.TextCellValue(o.status.label),
        ]);
      }

      final encoded = excel.encode();
      return encoded == null ? null : Uint8List.fromList(encoded);
    } catch (_) {
      return null;
    }
  }

  /// يكتب ملف .xlsx فعلياً على القرص (المسار المؤقت) — يُستخدم من الاختبار
  /// ومن ورقة المشاركة. يرجع الملف أو null عند الفشل.
  static Future<XFile?> writeXlsxFile(
    AppStore store, {
    PeriodReport? report,
    Directory? dir,
  }) async {
    try {
      final bytes = buildXlsxBytes(store, report: report);
      if (bytes == null) return null;
      final d = dir ?? await getTemporaryDirectory();
      final file = File('${d.path}/habba-report.xlsx');
      await file.writeAsBytes(bytes, flush: true);
      return XFile(file.path, mimeType: CSV_MIME_XLSX);
    } catch (_) {
      return null;
    }
  }

  /// يكتب ملف CSV متوافقاً مع Excel (BOM UTF-8 حتى يُقرأ العربي صحيحاً).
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

  static const CSV_MIME_XLSX =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  static double _salesOf(List<OrderItem> orders) =>
      orders.fold(0, (s, o) => s + o.sellTotal);
  static double _paidOf(List<OrderItem> orders) =>
      orders.fold(0, (s, o) => s + o.paid);
  static double _remainingOf(List<OrderItem> orders) =>
      orders.fold(0, (s, o) => s + o.remaining);
  static double _profitOf(AppStore store, List<OrderItem> orders) =>
      orders.fold(0.0, (s, o) => s + orderProfit(store, o));

  static pw.Widget _aggTable(String title, List<AggRow> rows) =>
      pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 10),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(title,
                style: pw.TextStyle(
                    fontSize: 15,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.green800)),
            pw.SizedBox(height: 4),
            pw.Table.fromTextArray(
              headers: const ['الاسم', 'الكمية', 'المبيعات', 'الربح'],
              data: rows
                  .map((a) => [a.name, '${a.qty}', fmtInt(a.sales), fmtInt(a.profit)])
                  .toList(),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.green50),
              cellAlignment: pw.Alignment.center,
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
      );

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