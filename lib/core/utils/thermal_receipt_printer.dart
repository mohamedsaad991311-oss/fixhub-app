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
  static const double defaultBottomMarginMm = 1.5;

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
  /// - إيصال عادي (isCommercial: false, centerOnly: false): يطبع نسختين (نسخة المركز + كعب العميل)
  /// - إيصال تجاري (isCommercial: true): يطبع نسخة المركز فقط (ورقة واحدة صغيرة بخط كبير)
  /// - طباعة سريعة من بره (centerOnly: true): يطبع نسخة المركز فقط (ورقة واحدة صغيرة بخط كبير)
  static Future<void> printRepairReceipt({
    required Receipt receipt,
    AppSettings? settings,
    bool isCommercial = false,
    bool centerOnly = false,
  }) async {
    try {
      final fontRegular = await PdfGoogleFonts.cairoRegular();
      final fontBold = await PdfGoogleFonts.cairoBold();
      final bottomMarginMm = await getBottomMarginMm();

      final rawShopName = settings?.shopName?.trim();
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
        marginTop: 0.6 * PdfPageFormat.mm,
        marginBottom: bottomMarginMm * PdfPageFormat.mm,
        marginLeft: 1.5 * PdfPageFormat.mm,
        marginRight: 4.0 * PdfPageFormat.mm,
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

      final printSingleCenterCopy = isCommercial || centerOnly;

      // ═══════════════════════════════════════════════════════════
      // الصفحة الأولى: نسخة المركز (حجم ورقة صغير جداً + خط كبير وواضح)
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
                      fontSize: 13.0,
                      fontWeight: pw.FontWeight.bold,
                      height: 0.9,
                    ),
                  ),
                ),
                pw.SizedBox(height: 0.6),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(vertical: 0.5),
                  color: PdfColors.black,
                  child: pw.Center(
                    child: pw.Text(
                      isCommercial
                          ? 'نسخة المركز (تجاري)'
                          : 'نسخة المركز',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 9.2,
                        fontWeight: pw.FontWeight.bold,
                        height: 0.9,
                      ),
                    ),
                  ),
                ),
                pw.SizedBox(height: 0.6),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      '#${receipt.receiptNumber}',
                      textDirection: pw.TextDirection.ltr,
                      style: pw.TextStyle(
                        fontSize: 11.0,
                        fontWeight: pw.FontWeight.bold,
                        height: 0.9,
                      ),
                    ),
                    pw.Text(
                      dateStr,
                      style: const pw.TextStyle(fontSize: 8.2, height: 0.9),
                    ),
                  ],
                ),
                pw.Divider(thickness: 0.5, height: 1.5),
                _kvRow('العميل:', receipt.customerName, compact: true),
                if (receipt.customerPhone?.isNotEmpty == true)
                  _kvRow('تليفون:', receipt.customerPhone!, compact: true),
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
                pw.Divider(thickness: 0.5, height: 1.5),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'الإجمالي: ${receipt.total.toStringAsFixed(0)}',
                      style: pw.TextStyle(
                        fontSize: 9.2,
                        fontWeight: pw.FontWeight.bold,
                        height: 0.9,
                      ),
                    ),
                    pw.Text(
                      'عربون: ${receipt.deposit.toStringAsFixed(0)}',
                      style: const pw.TextStyle(fontSize: 9.0, height: 0.9),
                    ),
                    pw.Text(
                      'متبقي: ${receipt.remainingAmount.toStringAsFixed(0)}',
                      style: pw.TextStyle(
                        fontSize: 9.2,
                        fontWeight: pw.FontWeight.bold,
                        height: 0.9,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 1.0),
                if (!isCommercial)
                  pw.Text(
                    'توقيع العميل: ...........................',
                    style: const pw.TextStyle(fontSize: 8.2, height: 0.9),
                  ),
                pw.SizedBox(height: 0.3),
              ],
            );
          },
        ),
      );

      // ═══════════════════════════════════════════════════════════
      // الصفحة الثانية: كعب استلام العميل
      // تطبع فقط في الإيصال العادي (مش تجاري ومش طباعة سريعة من بره)
      // ═══════════════════════════════════════════════════════════
      if (!printSingleCenterCopy) {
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
                        height: 0.96,
                      ),
                    ),
                  ),
                  if (shopPhone.isNotEmpty)
                    pw.Center(
                      child: pw.Text(
                        'للاستعلام: $shopPhone',
                        style: const pw.TextStyle(fontSize: 8.6, height: 0.96),
                      ),
                    ),
                  if (shopAddress.isNotEmpty)
                    pw.Center(
                      child: pw.Text(
                        shopAddress,
                        style: const pw.TextStyle(fontSize: 8.0, height: 0.96),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                  pw.SizedBox(height: 0.8),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(vertical: 0.6),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(width: 0.7),
                    ),
                    child: pw.Center(
                      child: pw.Text(
                        'كعب استلام العميل',
                        style: pw.TextStyle(
                          fontSize: 9.6,
                          fontWeight: pw.FontWeight.bold,
                          height: 0.96,
                        ),
                      ),
                    ),
                  ),
                  pw.SizedBox(height: 0.8),
                  if (receipt.receiptNumber.isNotEmpty)
                    pw.Center(
                      child: pw.BarcodeWidget(
                        barcode: pw.Barcode.code128(),
                        data: receipt.receiptNumber,
                        width: 94,
                        height: 12,
                        drawText: true,
                        textStyle: pw.TextStyle(
                          fontSize: 8.4,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                  pw.SizedBox(height: 0.8),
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
                  pw.SizedBox(height: 1.2),
                  pw.Center(
                    child: pw.BarcodeWidget(
                      barcode: pw.Barcode.qrCode(),
                      data: trackUrl,
                      width: 40,
                      height: 40,
                    ),
                  ),
                  pw.SizedBox(height: 0.6),
                  pw.Center(
                    child: pw.Text(
                      'امسح لمتابعة جهازك',
                      style: pw.TextStyle(
                        fontSize: 8.4,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                  pw.SizedBox(height: 1.2),
                  pw.Container(
                    padding: const pw.EdgeInsets.all(1.8),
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
                            fontSize: 7.8,
                            fontWeight: pw.FontWeight.bold,
                            height: 1.0,
                          ),
                          textAlign: pw.TextAlign.center,
                        ),
                        pw.SizedBox(height: 0.4),
                        pw.Text(
                          '• $disclaimer2',
                          style: pw.TextStyle(
                            fontSize: 7.8,
                            fontWeight: pw.FontWeight.bold,
                            height: 1.0,
                          ),
                          textAlign: pw.TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  if (terms.isNotEmpty) ...[
                    pw.SizedBox(height: 0.8),
                    pw.Text(
                      terms,
                      style: const pw.TextStyle(fontSize: 7.6, height: 1.0),
                      textAlign: pw.TextAlign.center,
                    ),
                  ],
                  pw.SizedBox(height: 0.6),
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
    final fontSize = compact ? 9.4 : 9.2;
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(vertical: compact ? 0.0 : 0.15),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.SizedBox(
            width: compact ? 48 : 54,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: fontSize,
                fontWeight: pw.FontWeight.bold,
                height: compact ? 0.9 : 0.96,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: fontSize,
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                height: compact ? 0.9 : 0.96,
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