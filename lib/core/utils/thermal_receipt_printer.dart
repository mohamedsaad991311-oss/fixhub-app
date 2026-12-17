// lib/core/utils/thermal_receipt_printer.dart

import 'package:flutter/foundation.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../features/receipts/data/models/receipt.dart';
import '../../features/settings/data/models/app_settings.dart';

class ThermalReceiptPrinter {
  ThermalReceiptPrinter._();

  /// طباعة إيصال استلام الصيانة 80mm في صفحتين منفصلتين
  /// الصفحة 1: نسخة المركز | الصفحة 2: كعب العميل (يقص بينهم أوتوماتيك في Xprinter 807)
  static Future<void> printRepairReceipt({
    required Receipt receipt,
    AppSettings? settings,
  }) async {
    try {
      final fontRegular = await PdfGoogleFonts.cairoRegular();
      final fontBold = await PdfGoogleFonts.cairoBold();

      final shopName = (settings?.shopName?.trim().isNotEmpty == true)
          ? settings!.shopName!.trim()
          : 'مركز الصيانة';
      final shopPhone = settings?.shopPhone?.trim() ?? '';
      final shopAddress = settings?.shopAddress?.trim() ?? '';
      final footer = (settings?.receiptFooter?.trim().isNotEmpty == true)
          ? settings!.receiptFooter!.trim()
          : 'المركز غير مسؤول عن البيانات أو الشرائح غير المسجلة بالإيصال';
      final terms = settings?.termsConditions?.trim() ?? '';

      final doc = pw.Document();
      const pageFormat = PdfPageFormat(
        80 * PdfPageFormat.mm,
        double.infinity,
        marginAll: 3.5 * PdfPageFormat.mm,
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
      // الصفحة الأولى: نسخة المركز (Shop Copy) -> قص أوتوماتيك بعدها
      // ═══════════════════════════════════════════════════════════
      doc.addPage(
        pw.Page(
          pageFormat: pageFormat,
          textDirection: pw.TextDirection.rtl,
          theme: theme,
          build: (ctx) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Center(
                  child: pw.Text(
                    shopName,
                    style: pw.TextStyle(
                      fontSize: 14,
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
                      style: const pw.TextStyle(fontSize: 8),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                pw.SizedBox(height: 3),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(vertical: 2),
                  color: PdfColors.black,
                  child: pw.Center(
                    child: pw.Text(
                      'إيصال استلام صيانة (نسخة المركز)',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 9,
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
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      dateStr,
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                  ],
                ),
                if (receipt.receiptNumber.isNotEmpty) ...[
                  pw.SizedBox(height: 3),
                  pw.Center(
                    child: pw.BarcodeWidget(
                      barcode: pw.Barcode.code128(),
                      data: receipt.receiptNumber,
                      width: 150,
                      height: 28,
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
                  'المدفوع (عربون):',
                  '${receipt.deposit.toStringAsFixed(0)} ج.م',
                ),
                _kvRow(
                  'المتبقي عند الاستلام:',
                  '${receipt.remainingAmount.toStringAsFixed(0)} ج.م',
                  bold: true,
                ),
                if (receipt.warrantyDays > 0)
                  _kvRow('الضمان:', '${receipt.warrantyDays} يوم'),
                pw.SizedBox(height: 8),
                pw.Text(
                  'توقيع العميل: ...........................',
                  style: const pw.TextStyle(fontSize: 8.5),
                ),
                pw.SizedBox(height: 4),
              ],
            );
          },
        ),
      );

      // ═══════════════════════════════════════════════════════════
      // الصفحة الثانية: كعب استلام العميل (Customer Stub)
      // ═══════════════════════════════════════════════════════════
      doc.addPage(
        pw.Page(
          pageFormat: pageFormat,
          textDirection: pw.TextDirection.rtl,
          theme: theme,
          build: (ctx) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Center(
                  child: pw.Text(
                    shopName,
                    style: pw.TextStyle(
                      fontSize: 13,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                if (shopPhone.isNotEmpty)
                  pw.Center(
                    child: pw.Text(
                      'للاستعلام: $shopPhone',
                      style: const pw.TextStyle(fontSize: 8.5),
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
                        fontSize: 9.5,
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
                      width: 150,
                      height: 28,
                      drawText: true,
                      textStyle: pw.TextStyle(
                        fontSize: 9,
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
                  'المتبقي:',
                  '${receipt.remainingAmount.toStringAsFixed(0)} ج.م',
                  bold: true,
                ),
                if (receipt.warrantyDays > 0)
                  _kvRow('الضمان:', '${receipt.warrantyDays} يوم'),
                _kvRow('التاريخ:', dateStr),
                pw.Divider(thickness: 0.5, height: 6),
                if (terms.isNotEmpty)
                  pw.Text(
                    terms,
                    style: const pw.TextStyle(fontSize: 7.5),
                    textAlign: pw.TextAlign.center,
                  ),
                pw.Text(
                  footer,
                  style: const pw.TextStyle(fontSize: 7.5),
                  textAlign: pw.TextAlign.center,
                ),
                pw.SizedBox(height: 4),
              ],
            );
          },
        ),
      );

      final bytes = await doc.save();
      await Printing.layoutPdf(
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
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 58,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: 8.5,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 8.5,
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
