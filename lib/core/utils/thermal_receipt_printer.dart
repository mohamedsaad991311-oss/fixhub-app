// lib/core/utils/thermal_receipt_printer.dart

import 'package:flutter/foundation.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../features/receipts/data/models/receipt.dart';
import '../../features/settings/data/models/app_settings.dart';

class ThermalReceiptPrinter {
  ThermalReceiptPrinter._();

  /// طباعة إيصال استلام الصيانة 80mm (عرض طباعة فعلي 72mm لمنع القص من اليمين في Xprinter 807)
  /// إذا كان isCommercial = true يطبع نسخة المركز فقط (ورقة واحدة)
  static Future<void> printRepairReceipt({
    required Receipt receipt,
    AppSettings? settings,
    bool isCommercial = false,
  }) async {
    try {
      final fontRegular = await PdfGoogleFonts.cairoRegular();
      final fontBold = await PdfGoogleFonts.cairoBold();

      final shopName = (settings?.shopName?.trim().isNotEmpty == true)
          ? settings!.shopName!.trim()
          : 'مركز الصيانة';
      final shopPhone = settings?.shopPhone?.trim() ?? '';
      final shopAddress = settings?.shopAddress?.trim() ?? '';
      final terms = settings?.termsConditions?.trim() ?? '';

      // البنود الأساسية المطلوبة لإخلاء المسؤولية
      const disclaimer1 = 'المركز غير مسؤول عن الملحقات غير المسجلة بالإيصال.';
      const disclaimer2 =
          'المركز غير مسؤول عن أي عطل غير العطل الذي تم استلام الجهاز من أجله.';

      final doc = pw.Document();

      // ضبط العرض على 72mm (المساحة الفعلية للرأس الحراري في Xprinter 807) مع هامش أيمن أكبر لمنع القص
      const pageFormat = PdfPageFormat(
        72 * PdfPageFormat.mm,
        double.infinity,
        marginTop: 3 * PdfPageFormat.mm,
        marginBottom: 12 * PdfPageFormat.mm,
        marginLeft: 2 * PdfPageFormat.mm,
        marginRight: 6 * PdfPageFormat.mm,
      );

      final theme = pw.ThemeData.withFont(
        base: fontRegular,
        bold: fontBold,
      );

      final dateStr = _formatDateTime(receipt.createdAt ?? DateTime.now());
      final issuesText = receipt.issues.isEmpty
          ? 'فحص عام'
          : receipt.issues.map((e) => e.title).join(' + ');
      final accList = receipt.accessories
          .where((a) => a.isIncluded)
          .map((a) => a.name)
          .toList();
      final accText = accList.isEmpty ? 'بدون ملحقات' : accList.join('، ');

      // ═══════════════════════════════════════════════════════════
      // الصفحة الأولى: نسخة المركز (Shop Copy)
      // ═══════════════════════════════════════════════════════════
      doc.addPage(
        pw.Page(
          pageFormat: pageFormat,
          textDirection: pw.TextDirection.rtl,
          theme: theme,
          build: (ctx) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Center(
                  child: pw.Text(
                    shopName,
                    style: pw.TextStyle(
                      fontSize: 13.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                if (shopPhone.isNotEmpty)
                  pw.Center(
                    child: pw.Text(
                      'ت: $shopPhone',
                      style: const pw.TextStyle(fontSize: 8.5),
                    ),
                  ),
                if (shopAddress.isNotEmpty)
                  pw.Center(
                    child: pw.Text(
                      shopAddress,
                      style: const pw.TextStyle(fontSize: 7.5),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                pw.SizedBox(height: 3),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(vertical: 2),
                  color: PdfColors.black,
                  child: pw.Center(
                    child: pw.Text(
                      isCommercial
                          ? 'إيصال استلام صيانة (تجاري - نسخة المركز)'
                          : 'إيصال استلام صيانة (نسخة المركز)',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 8.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      '#${receipt.receiptNumber}',
                      textDirection: pw.TextDirection.ltr,
                      style: pw.TextStyle(
                        fontSize: 10.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      dateStr,
                      style: const pw.TextStyle(fontSize: 7.5),
                    ),
                  ],
                ),
                if (receipt.receiptNumber.isNotEmpty) ...[
                  pw.SizedBox(height: 3),
                  pw.Center(
                    child: pw.BarcodeWidget(
                      barcode: pw.Barcode.code128(),
                      data: receipt.receiptNumber,
                      width: 115,
                      height: 26,
                      drawText: false,
                    ),
                  ),
                ],
                pw.Divider(thickness: 0.7, height: 8),
                _kvRow('العميل:', receipt.customerName),
                if (receipt.customerPhone?.isNotEmpty == true)
                  _kvRow('التليفون:', receipt.customerPhone!),
                _kvRow('الجهاز:', receipt.deviceFullName),
                if (receipt.deviceColor?.isNotEmpty == true)
                  _kvRow('اللون:', receipt.deviceColor!),
                if (receipt.devicePassword?.isNotEmpty == true)
                  _kvRow('القفل:', receipt.devicePassword!),
                if (receipt.lockPatternImage?.isNotEmpty == true)
                  _kvRow('النمط:', receipt.lockPatternImage!),
                if (receipt.deviceImei?.isNotEmpty == true)
                  _kvRow('IMEI:', receipt.deviceImei!),
                if (receipt.conditionNotes?.isNotEmpty == true)
                  _kvRow('الحالة:', receipt.conditionNotes!),
                _kvRow('الأعطال:', issuesText),
                _kvRow('الملحقات:', accText),
                if (receipt.notes?.isNotEmpty == true)
                  _kvRow('ملاحظات:', receipt.notes!),
                pw.Divider(thickness: 0.7, height: 8),
                _kvRow(
                  'الإجمالي:',
                  '${receipt.total.toStringAsFixed(0)} ج.م',
                  bold: true,
                ),
                _kvRow(
                  'العربون المدفوع:',
                  '${receipt.deposit.toStringAsFixed(0)} ج.م',
                ),
                _kvRow(
                  'المتبقي عند الاستلام:',
                  '${receipt.remainingAmount.toStringAsFixed(0)} ج.م',
                  bold: true,
                ),
                if (receipt.warrantyDays > 0)
                  _kvRow('الضمان:', '${receipt.warrantyDays} يوم'),
                if (!isCommercial) ...[
                  pw.SizedBox(height: 8),
                  pw.Text(
                    'توقيع العميل: ...........................',
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                ],
                pw.SizedBox(height: 4),
              ],
            );
          },
        ),
      );

      // ═══════════════════════════════════════════════════════════
      // الصفحة الثانية: كعب استلام العميل (لا يُطبع في حالة التجاري)
      // ═══════════════════════════════════════════════════════════
      if (!isCommercial) {
        doc.addPage(
          pw.Page(
            pageFormat: pageFormat,
            textDirection: pw.TextDirection.rtl,
            theme: theme,
            build: (ctx) {
              return pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Center(
                    child: pw.Text(
                      shopName,
                      style: pw.TextStyle(
                        fontSize: 12.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                  if (shopPhone.isNotEmpty)
                    pw.Center(
                      child: pw.Text(
                        'للاستعلام: $shopPhone',
                        style: const pw.TextStyle(fontSize: 8),
                      ),
                    ),
                  pw.SizedBox(height: 3),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(vertical: 2),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(width: 0.8),
                    ),
                    child: pw.Center(
                      child: pw.Text(
                        'كعب استلام العميل',
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  if (receipt.receiptNumber.isNotEmpty)
                    pw.Center(
                      child: pw.BarcodeWidget(
                        barcode: pw.Barcode.code128(),
                        data: receipt.receiptNumber,
                        width: 115,
                        height: 26,
                        drawText: true,
                        textStyle: pw.TextStyle(
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                  pw.SizedBox(height: 4),
                  _kvRow('العميل:', receipt.customerName),
                  _kvRow('الجهاز:', receipt.deviceFullName),
                  _kvRow('العطل:', issuesText),
                  _kvRow('الملحقات:', accText),
                  _kvRow(
                    'الإجمالي:',
                    '${receipt.total.toStringAsFixed(0)} ج.م',
                  ),
                  _kvRow(
                    'العربون:',
                    '${receipt.deposit.toStringAsFixed(0)} ج.م',
                  ),
                  _kvRow(
                    'المتبقي:',
                    '${receipt.remainingAmount.toStringAsFixed(0)} ج.م',
                    bold: true,
                  ),
                  if (receipt.warrantyDays > 0)
                    _kvRow('الضمان:', '${receipt.warrantyDays} يوم'),
                  _kvRow('التاريخ:', dateStr),
                  pw.SizedBox(height: 4),
                  // إطار واضح وبارز لبنود إخلاء المسؤولية
                  pw.Container(
                    padding: const pw.EdgeInsets.all(4),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(width: 0.7),
                      borderRadius: const pw.BorderRadius.all(
                        pw.Radius.circular(3),
                      ),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Text(
                          '• $disclaimer1',
                          style: pw.TextStyle(
                            fontSize: 7.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                          textAlign: pw.TextAlign.center,
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          '• $disclaimer2',
                          style: pw.TextStyle(
                            fontSize: 8,
                            fontWeight: pw.FontWeight.bold,
                          ),
                          textAlign: pw.TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  if (terms.isNotEmpty) ...[
                    pw.SizedBox(height: 3),
                    pw.Text(
                      terms,
                      style: const pw.TextStyle(fontSize: 7),
                      textAlign: pw.TextAlign.center,
                    ),
                  ],
                  pw.SizedBox(height: 4),
                ],
              );
            },
          ),
        );
      }

      final bytes = await doc.save();
      final printers = await Printing.listPrinters(); final defaultPrinter = printers.firstWhere((pr) => pr.isDefault, orElse: () => printers.first); await Printing.directPrintPdf(printer: defaultPrinter, 
        name: 'Receipt_${receipt.receiptNumber}',
        format: pageFormat,
        onLayout: (_) async => bytes,
      );
    } catch (e) {
      debugPrint('ThermalReceiptPrinter error: $e');
    }
  }

  static pw.Widget _kvRow(String label, String value, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.SizedBox(
            width: 56,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 8,
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _formatDateTime(DateTime dt) {
    final y = dt.year;
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$y/$m/$d $h:$min';
  }
}
