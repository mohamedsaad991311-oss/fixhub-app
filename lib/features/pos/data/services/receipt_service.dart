// lib/features/pos/data/services/receipt_service.dart

import 'package:flutter/foundation.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ReceiptService {
  static Future<void> printReceipt({
    required String shopName,
    required String shopPhone,
    required List items,
    required double totalAmount,
    required String paymentMethod,
    String? customerName,
    String? customerPhone,
    String? address,
    required double paidAmount,
    String? invoiceId,
    String? shopAddress,
  }) async {
    try {
      final fontRegular = await PdfGoogleFonts.cairoRegular();
      final fontBold = await PdfGoogleFonts.cairoBold();

      final doc = pw.Document();
      const pageFormat = PdfPageFormat(
        80 * PdfPageFormat.mm,
        double.infinity,
        marginAll: 3 * PdfPageFormat.mm,
      );

      final theme = pw.ThemeData.withFont(
        base: fontRegular,
        bold: fontBold,
      );

      final now = DateTime.now();
      final dateStr =
          '${now.year}/${now.month.toString().padLeft(2, '0')}/${now.day.toString().padLeft(2, '0')}';
      final timeStr =
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      final invoiceNum = (invoiceId != null && invoiceId.trim().isNotEmpty)
          ? invoiceId.trim()
          : 'INV-${now.millisecondsSinceEpoch.toString().substring(7)}';
      final remaining = totalAmount - paidAmount;

      doc.addPage(
        pw.Page(
          pageFormat: pageFormat,
          textDirection: pw.TextDirection.rtl,
          theme: theme,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Center(
                  child: pw.Text(
                    shopName,
                    style: pw.TextStyle(
                      fontSize: 15,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                if (shopPhone.trim().isNotEmpty && shopPhone != 'غير مسجل')
                  pw.Center(
                    child: pw.Text(
                      'ت: $shopPhone',
                      style: const pw.TextStyle(fontSize: 8.5),
                    ),
                  ),
                if (shopAddress != null && shopAddress.trim().isNotEmpty)
                  pw.Center(
                    child: pw.Text(
                      shopAddress.trim(),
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
                      'فاتورة مبيعات',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 9.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Container(
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(width: 0.5),
                  ),
                  padding: const pw.EdgeInsets.all(3),
                  child: pw.Column(
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            'فاتورة: $invoiceNum',
                            style: pw.TextStyle(
                              fontSize: 8,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.Text(
                            'الدفع: $paymentMethod',
                            style: const pw.TextStyle(fontSize: 8),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 2),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            'التاريخ: $dateStr',
                            style: const pw.TextStyle(fontSize: 7.5),
                          ),
                          pw.Text(
                            'الوقت: $timeStr',
                            style: const pw.TextStyle(fontSize: 7.5),
                          ),
                        ],
                      ),
                      if (customerName != null &&
                          customerName.trim().isNotEmpty) ...[
                        pw.SizedBox(height: 2),
                        pw.Align(
                          alignment: pw.Alignment.centerRight,
                          child: pw.Text(
                            'العميل: ${customerName.trim()}',
                            style: const pw.TextStyle(fontSize: 8),
                          ),
                        ),
                      ],
                      if (customerPhone != null &&
                          customerPhone.trim().isNotEmpty) ...[
                        pw.SizedBox(height: 2),
                        pw.Align(
                          alignment: pw.Alignment.centerRight,
                          child: pw.Text(
                            'تليفون العميل: ${customerPhone.trim()}',
                            style: const pw.TextStyle(fontSize: 8),
                          ),
                        ),
                      ],
                      if (address != null && address.trim().isNotEmpty) ...[
                        pw.SizedBox(height: 2),
                        pw.Align(
                          alignment: pw.Alignment.centerRight,
                          child: pw.Text(
                            'العنوان: ${address.trim()}',
                            style: const pw.TextStyle(fontSize: 7.5),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Center(
                  child: pw.BarcodeWidget(
                    barcode: pw.Barcode.code128(),
                    data: invoiceNum,
                    width: 145,
                    height: 24,
                    drawText: false,
                  ),
                ),
                pw.SizedBox(height: 5),
                pw.Table(
                  border: pw.TableBorder.all(width: 0.5),
                  columnWidths: {
                    0: const pw.FlexColumnWidth(4.4),
                    1: const pw.FlexColumnWidth(1.0),
                    2: const pw.FlexColumnWidth(1.6),
                    3: const pw.FlexColumnWidth(1.8),
                  },
                  children: [
                    pw.TableRow(
                      decoration:
                          const pw.BoxDecoration(color: PdfColors.grey300),
                      children: [
                        _th('الصنف'),
                        _th('العدد'),
                        _th('السعر'),
                        _th('الإجمالي'),
                      ],
                    ),
                    ...items.map((raw) {
                      final item = raw as Map;
                      final name = (item['name'] ?? '').toString();
                      final imei = (item['imei'] ?? '').toString().trim();
                      final displayName =
                          imei.isNotEmpty ? '$name\nIMEI: $imei' : name;
                      final qty = item['qty'] ?? item['quantity'] ?? 1;
                      final price =
                          ((item['price'] ?? item['unit_price']) as num?)
                                  ?.toStringAsFixed(0) ??
                              '0';
                      final lineTotal =
                          ((item['total'] ?? item['line_total']) as num?)
                                  ?.toStringAsFixed(0) ??
                              '0';

                      return pw.TableRow(
                        children: [
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(2),
                            child: pw.Text(
                              displayName,
                              style: const pw.TextStyle(fontSize: 7.5),
                            ),
                          ),
                          _td('$qty'),
                          _td(price),
                          _td(lineTotal),
                        ],
                      );
                    }),
                  ],
                ),
                pw.SizedBox(height: 6),
                pw.Table(
                  border: pw.TableBorder.all(width: 0.5),
                  columnWidths: {
                    0: const pw.FlexColumnWidth(3),
                    1: const pw.FlexColumnWidth(2),
                  },
                  children: [
                    pw.TableRow(
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(2.5),
                          child: pw.Text(
                            'الإجمالي المطلوب:',
                            style: pw.TextStyle(
                              fontSize: 8.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(2.5),
                          child: pw.Text(
                            '${totalAmount.toStringAsFixed(0)} ج.م',
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                            ),
                            textAlign: pw.TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                    pw.TableRow(
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(2),
                          child: pw.Text(
                            'المدفوع:',
                            style: const pw.TextStyle(fontSize: 8),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(2),
                          child: pw.Text(
                            '${paidAmount.toStringAsFixed(0)} ج.م',
                            style: const pw.TextStyle(fontSize: 8),
                            textAlign: pw.TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                    if (remaining > 0.01)
                      pw.TableRow(
                        children: [
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(2.5),
                            child: pw.Text(
                              'المتبقي (آجل):',
                              style: pw.TextStyle(
                                fontSize: 8.5,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(2.5),
                            child: pw.Text(
                              '${remaining.toStringAsFixed(0)} ج.م',
                              style: pw.TextStyle(
                                fontSize: 8.5,
                                fontWeight: pw.FontWeight.bold,
                              ),
                              textAlign: pw.TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                pw.SizedBox(height: 6),
                pw.Center(
                  child: pw.Text(
                    'شكراً لزيارتكم — نتشرف بخدمتكم دائماً',
                    style: pw.TextStyle(
                      fontSize: 8.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  'شروط الاستبدال والضمان:',
                  style: pw.TextStyle(
                    fontSize: 7,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  '• يجب إحضار أصل الفاتورة والعبوة بحالتها الأصلية عند الاستبدال.',
                  style: const pw.TextStyle(fontSize: 6.5),
                ),
                pw.Text(
                  '• الضمان لا يشمل سوء الاستخدام أو الكسر أو السوائل.',
                  style: const pw.TextStyle(fontSize: 6.5),
                ),
                pw.SizedBox(height: 4),
              ],
            );
          },
        ),
      );

      final pdfBytes = await doc.save();
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdfBytes,
        name: 'Sale_$invoiceNum',
      );
    } catch (e) {
      debugPrint('ReceiptService print error: $e');
    }
  }

  /// عقد شراء جهاز موبايل مستعمل 80mm لحماية المركز قانونياً
  static Future<void> printUsedPhonePurchaseContract({
    required String shopName,
    required String shopPhone,
    required String deviceName,
    required String imei,
    required double purchasePrice,
    required String sellerName,
    required String sellerPhone,
    required String sellerNationalId,
    String? batteryHealth,
    String? condition,
    String? accessories,
  }) async {
    try {
      final fontRegular = await PdfGoogleFonts.cairoRegular();
      final fontBold = await PdfGoogleFonts.cairoBold();

      final doc = pw.Document();
      const pageFormat = PdfPageFormat(
        80 * PdfPageFormat.mm,
        double.infinity,
        marginAll: 3 * PdfPageFormat.mm,
      );

      final theme = pw.ThemeData.withFont(
        base: fontRegular,
        bold: fontBold,
      );

      final now = DateTime.now();
      final dateStr =
          '${now.year}/${now.month.toString().padLeft(2, '0')}/${now.day.toString().padLeft(2, '0')}';
      final timeStr =
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      final contractNum =
          'BUY-${now.millisecondsSinceEpoch.toString().substring(6)}';

      doc.addPage(
        pw.Page(
          pageFormat: pageFormat,
          textDirection: pw.TextDirection.rtl,
          theme: theme,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Center(
                  child: pw.Text(
                    shopName,
                    style: pw.TextStyle(
                      fontSize: 15,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                if (shopPhone.trim().isNotEmpty)
                  pw.Center(
                    child: pw.Text(
                      'ت: $shopPhone',
                      style: const pw.TextStyle(fontSize: 8.5),
                    ),
                  ),
                pw.SizedBox(height: 3),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(vertical: 2.5),
                  color: PdfColors.black,
                  child: pw.Center(
                    child: pw.Text(
                      'عقد شراء جهاز مستعمل وإقرار ملكية',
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
                      'رقم العقد: $contractNum',
                      style: pw.TextStyle(
                        fontSize: 7.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      '$dateStr  $timeStr',
                      style: const pw.TextStyle(fontSize: 7.5),
                    ),
                  ],
                ),
                pw.SizedBox(height: 4),
                pw.Center(
                  child: pw.BarcodeWidget(
                    barcode: pw.Barcode.code128(),
                    data: imei.isNotEmpty ? imei : contractNum,
                    width: 150,
                    height: 24,
                    drawText: false,
                  ),
                ),
                pw.SizedBox(height: 5),

                // بيانات الجهاز
                pw.Container(
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(width: 0.6),
                  ),
                  padding: const pw.EdgeInsets.all(4),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'أولاً: بيانات الجهاز المباع للمركز',
                        style: pw.TextStyle(
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Divider(height: 4, thickness: 0.4),
                      pw.Text(
                        'الموديل: $deviceName',
                        style: pw.TextStyle(
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'السيريال / IMEI: $imei',
                        style: pw.TextStyle(
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      if (batteryHealth != null &&
                          batteryHealth.trim().isNotEmpty)
                        pw.Text(
                          'نسبة البطارية: ${batteryHealth.trim()}%',
                          style: const pw.TextStyle(fontSize: 7.5),
                        ),
                      if (condition != null && condition.trim().isNotEmpty)
                        pw.Text(
                          'الحالة الظاهرية: ${condition.trim()}',
                          style: const pw.TextStyle(fontSize: 7.5),
                        ),
                      if (accessories != null && accessories.trim().isNotEmpty)
                        pw.Text(
                          'الملحقات: ${accessories.trim()}',
                          style: const pw.TextStyle(fontSize: 7.5),
                        ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'ثمن الشراء المدفوع: ${purchasePrice.toStringAsFixed(0)} ج.م',
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 5),

                // بيانات البائع
                pw.Container(
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(width: 0.6),
                  ),
                  padding: const pw.EdgeInsets.all(4),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'ثانياً: بيانات البائع (الطرف الأول)',
                        style: pw.TextStyle(
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Divider(height: 4, thickness: 0.4),
                      pw.Text(
                        'الاسم بالكامل: $sellerName',
                        style: pw.TextStyle(
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'الرقم القومي: $sellerNationalId',
                        style: pw.TextStyle(
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'رقم الهاتف: $sellerPhone',
                        style: const pw.TextStyle(fontSize: 8),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 5),

                // الإقرار القانوني
                pw.Text(
                  'إقرار والتزام قانوني:',
                  style: pw.TextStyle(
                    fontSize: 7.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  'أقر أنا الموقع أدناه بأن الجهاز الموضح أعلاه ملكي الخاص وحيازتي القانونية الكاملة، وأنه خالٍ تماماً من أي بلاغات سرقة أو فقد أو قيود حسابات (iCloud / Google)، وأتحمل كامل المسؤولية الجنائية والمدنية إذا ثبت خلاف ذلك، وقد استلمت كامل الثمن نقداً.',
                  style: const pw.TextStyle(fontSize: 6.8),
                ),
                pw.SizedBox(height: 10),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'توقيع البائع: ....................',
                      style: pw.TextStyle(
                        fontSize: 7.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'ختم المركز',
                      style: pw.TextStyle(
                        fontSize: 7.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 6),
              ],
            );
          },
        ),
      );

      final pdfBytes = await doc.save();
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdfBytes,
        name: 'UsedPhoneContract_$contractNum',
      );
    } catch (e) {
      debugPrint('Contract print error: $e');
    }
  }

  static pw.Widget _th(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2, horizontal: 1),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 7.5,
          fontWeight: pw.FontWeight.bold,
        ),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  static pw.Widget _td(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(2),
      child: pw.Text(
        text,
        style: const pw.TextStyle(fontSize: 7.5),
        textAlign: pw.TextAlign.center,
      ),
    );
  }
}
