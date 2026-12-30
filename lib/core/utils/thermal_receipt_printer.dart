// lib/core/utils/thermal_receipt_printer.dart

import 'package:flutter/foundation.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/receipts/data/models/receipt.dart';
import '../../features/settings/data/models/app_settings.dart';
import 'whatsapp_receipt_helper.dart';

class ThermalReceiptPrinter {
  ThermalReceiptPrinter._();

  static const String _bottomMarginKey = 'thermal_receipt_bottom_margin_mm';
  static const double defaultBottomMarginMm = 2.0;

  static const String _selectedPrinterKey = 'thermal_receipt_printer_name';

  static Future<double> getBottomMarginMm() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_bottomMarginKey) ?? defaultBottomMarginMm;
  }

  static Future<void> setBottomMarginMm(double value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_bottomMarginKey, value.clamp(0.0, 30.0));
  }

  static Future<String?> getSelectedPrinterName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_selectedPrinterKey);
  }

  static Future<void> setSelectedPrinterName(String? name) async {
    final prefs = await SharedPreferences.getInstance();
    if (name == null || name.isEmpty) {
      await prefs.remove(_selectedPrinterKey);
    } else {
      await prefs.setString(_selectedPrinterKey, name);
    }
  }

  /// طباعة إيصال استلام الصيانة 80mm (عرض طباعة فعلي 72mm لطابعة Xprinter 807)
  /// إذا كان isCommercial = true يطبع نسخة المركز فقط (ورقة واحدة مضغوطة)
  static Future<void> printRepairReceipt({
    required Receipt receipt,
    AppSettings? settings,
    bool isCommercial = false,
  }) async {
    try {
      final fontRegular = await PdfGoogleFonts.cairoRegular();
      final fontBold = await PdfGoogleFonts.cairoBold();
      final bottomMarginMm = await getBottomMarginMm();

      final rawShopName = settings?.shopName?.trim();
      if (rawShopName == null || rawShopName.isEmpty) {
        debugPrint(
          'ThermalReceiptPrinter: تنبيه - settings.shopName فاضية أو null',
        );
      }

      final shopName = (rawShopName != null && rawShopName.isNotEmpty)
          ? rawShopName
          : 'بودى جروب';
      final shopPhone = settings?.shopPhone?.trim() ?? '';
      final shopAddress = settings?.shopAddress?.trim() ?? '';
      final terms = settings?.termsConditions?.trim() ?? '';

      const disclaimer1 = 'المركز غير مسؤول عن الملحقات غير المسجلة بالإيصال.';
      const disclaimer2 =
          'المركز غير مسؤول عن أي عطل غير العطل الذي تم استلام الجهاز من أجله.';

      final doc = pw.Document();

      final pageFormat = PdfPageFormat(
        72 * PdfPageFormat.mm,
        double.infinity,
        marginTop: 1.0 * PdfPageFormat.mm,
        marginBottom: bottomMarginMm * PdfPageFormat.mm,
        marginLeft: 1.5 * PdfPageFormat.mm,
        marginRight: 4.5 * PdfPageFormat.mm,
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
      final trackUrl = WhatsappReceiptHelper.buildTrackUrl(receipt);

      // ═══════════════════════════════════════════════════════════
      // الصفحة الأولى: نسخة المركز (مضغوطة وخط أوضح)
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
                      fontSize: 12.5,
                      fontWeight: pw.FontWeight.bold,
                      height: 1.0,
                    ),
                  ),
                ),
                if (shopPhone.isNotEmpty)
                  pw.Center(
                    child: pw.Text(
                      'ت: $shopPhone',
                      style: const pw.TextStyle(fontSize: 7.8, height: 1.0),
                    ),
                  ),
                if (shopAddress.isNotEmpty)
                  pw.Center(
                    child: pw.Text(
                      shopAddress,
                      style: const pw.TextStyle(fontSize: 7.2, height: 1.0),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                pw.SizedBox(height: 1.0),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(vertical: 0.8),
                  color: PdfColors.black,
                  child: pw.Center(
                    child: pw.Text(
                      isCommercial
                          ? 'إيصال استلام صيانة (تجاري)'
                          : 'إيصال استلام صيانة (نسخة المركز)',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 8.0,
                        fontWeight: pw.FontWeight.bold,
                        height: 1.0,
                      ),
                    ),
                  ),
                ),
                pw.SizedBox(height: 1.0),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      '#${receipt.receiptNumber}',
                      textDirection: pw.TextDirection.ltr,
                      style: pw.TextStyle(
                        fontSize: 9.5,
                        fontWeight: pw.FontWeight.bold,
                        height: 1.0,
                      ),
                    ),
                    pw.Text(
                      dateStr,
                      style: const pw.TextStyle(fontSize: 7.2, height: 1.0),
                    ),
                  ],
                ),
                if (receipt.receiptNumber.isNotEmpty) ...[
                  pw.SizedBox(height: 0.8),
                  pw.Center(
                    child: pw.BarcodeWidget(
                      barcode: pw.Barcode.code128(),
                      data: receipt.receiptNumber,
                      width: 96,
                      height: 12,
                      drawText: false,
                    ),
                  ),
                ],
                pw.Divider(thickness: 0.5, height: 2.5),
                _kvRow('العميل:', receipt.customerName, compact: true),
                if (receipt.customerPhone?.isNotEmpty == true)
                  _kvRow('التليفون:', receipt.customerPhone!, compact: true),
                _kvRow('الجهاز:', receipt.deviceFullName, compact: true),
                if (receipt.deviceColor?.isNotEmpty == true)
                  _kvRow('اللون:', receipt.deviceColor!, compact: true),
                if (receipt.devicePassword?.isNotEmpty == true)
                  _kvRow('القفل:', receipt.devicePassword!, compact: true),
                if (receipt.lockPatternImage?.isNotEmpty == true)
                  _kvRow('النمط:', receipt.lockPatternImage!, compact: true),
                if (receipt.deviceImei?.isNotEmpty == true)
                  _kvRow('IMEI:', receipt.deviceImei!, compact: true),
                if (receipt.conditionNotes?.isNotEmpty == true)
                  _kvRow('الحالة:', receipt.conditionNotes!, compact: true),
                _kvRow('الأعطال:', issuesText, compact: true),
                _kvRow('الملحقات:', accText, compact: true),
                if (receipt.notes?.isNotEmpty == true)
                  _kvRow('ملاحظات:', receipt.notes!, compact: true),
                pw.Divider(thickness: 0.5, height: 2.5),
                _kvRow(
                  'الإجمالي:',
                  '${receipt.total.toStringAsFixed(0)} ج.م',
                  bold: true,
                  compact: true,
                ),
                _kvRow(
                  'العربون:',
                  '${receipt.deposit.toStringAsFixed(0)} ج.م',
                  compact: true,
                ),
                _kvRow(
                  'المتبقي:',
                  '${receipt.remainingAmount.toStringAsFixed(0)} ج.م',
                  bold: true,
                  compact: true,
                ),
                if (receipt.warrantyDays > 0)
                  _kvRow(
                    'الضمان:',
                    '${receipt.warrantyDays} يوم',
                    compact: true,
                  ),
                if (!isCommercial) ...[
                  pw.SizedBox(height: 2.5),
                  pw.Text(
                    'توقيع العميل: ...........................',
                    style: const pw.TextStyle(fontSize: 7.5, height: 1.0),
                  ),
                ],
                pw.SizedBox(height: 0.5),
              ],
            );
          },
        ),
      );

      // ═══════════════════════════════════════════════════════════
      // الصفحة الثانية: كعب استلام العميل — تطبع فقط لو مش تجاري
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
                        height: 1.02,
                      ),
                    ),
                  ),
                  if (shopPhone.isNotEmpty)
                    pw.Center(
                      child: pw.Text(
                        'للاستعلام: $shopPhone',
                        style: const pw.TextStyle(fontSize: 7.8, height: 1.02),
                      ),
                    ),
                  pw.SizedBox(height: 1.0),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(vertical: 0.8),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(width: 0.7),
                    ),
                    child: pw.Center(
                      child: pw.Text(
                        'كعب استلام العميل',
                        style: pw.TextStyle(
                          fontSize: 8.8,
                          fontWeight: pw.FontWeight.bold,
                          height: 1.02,
                        ),
                      ),
                    ),
                  ),
                  pw.SizedBox(height: 1.0),
                  if (receipt.receiptNumber.isNotEmpty)
                    pw.Center(
                      child: pw.BarcodeWidget(
                        barcode: pw.Barcode.code128(),
                        data: receipt.receiptNumber,
                        width: 98,
                        height: 14,
                        drawText: true,
                        textStyle: pw.TextStyle(
                          fontSize: 7.8,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                  pw.SizedBox(height: 1.0),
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
                  pw.SizedBox(height: 1.8),
                  pw.Center(
                    child: pw.BarcodeWidget(
                      barcode: pw.Barcode.qrCode(),
                      data: trackUrl,
                      width: 44,
                      height: 44,
                    ),
                  ),
                  pw.SizedBox(height: 0.8),
                  pw.Center(
                    child: pw.Text(
                      'امسح الكود لمتابعة حالة جهازك',
                      style: pw.TextStyle(
                        fontSize: 7.4,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                  pw.SizedBox(height: 1.8),
                  pw.Container(
                    padding: const pw.EdgeInsets.all(2.0),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(width: 0.6),
                      borderRadius: const pw.BorderRadius.all(
                        pw.Radius.circular(2.0),
                      ),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Text(
                          '• $disclaimer1',
                          style: pw.TextStyle(
                            fontSize: 7.2,
                            fontWeight: pw.FontWeight.bold,
                            height: 1.05,
                          ),
                          textAlign: pw.TextAlign.center,
                        ),
                        pw.SizedBox(height: 0.6),
                        pw.Text(
                          '• $disclaimer2',
                          style: pw.TextStyle(
                            fontSize: 7.2,
                            fontWeight: pw.FontWeight.bold,
                            height: 1.05,
                          ),
                          textAlign: pw.TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  if (terms.isNotEmpty) ...[
                    pw.SizedBox(height: 1.0),
                    pw.Text(
                      terms,
                      style: const pw.TextStyle(fontSize: 7.0, height: 1.05),
                      textAlign: pw.TextAlign.center,
                    ),
                  ],
                  pw.SizedBox(height: 1.0),
                ],
              );
            },
          ),
        );
      }

      final bytes = await doc.save();
      final printers = await Printing.listPrinters();
      if (printers.isEmpty) {
        debugPrint('ThermalReceiptPrinter: لا توجد طابعات متصلة');
        return;
      }
      final savedName = await getSelectedPrinterName();
      final targetPrinter = printers.firstWhere(
        (pr) => savedName != null && pr.name == savedName,
        orElse: () => printers.firstWhere(
          (pr) => pr.isDefault,
          orElse: () => printers.first,
        ),
      );
      await Printing.directPrintPdf(
        printer: targetPrinter,
        name: 'Receipt_${receipt.receiptNumber}',
        format: pageFormat,
        onLayout: (_) async => bytes,
      );
    } catch (e) {
      debugPrint('ThermalReceiptPrinter error: $e');
    }
  }

  static pw.Widget _kvRow(
    String label,
    String value, {
    bool bold = false,
    bool compact = false,
  }) {
    final fontSize = compact ? 7.6 : 8.0;
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(vertical: compact ? 0.1 : 0.25),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.SizedBox(
            width: compact ? 45 : 49,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: fontSize,
                fontWeight: pw.FontWeight.bold,
                height: 1.02,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: fontSize,
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                height: 1.02,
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