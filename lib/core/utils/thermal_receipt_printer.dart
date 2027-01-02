// lib/core/utils/thermal_receipt_printer.dart

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/receipts/data/models/receipt.dart';
import '../../features/settings/data/models/app_settings.dart';
import 'whatsapp_receipt_helper.dart';

/// إعدادات الطباعة الحرارية الكاملة (تُحفظ محلياً في SharedPreferences)
class ThermalPrintConfig {
  final double paperWidthMm;
  final double marginTopMm;
  final double marginBottomMm;
  final double marginLeftMm;
  final double marginRightMm;
  final double fontScale;
  final double lineHeight;
  final double rowSpacing;

  // خيارات الإظهار/الإخفاء (ON/OFF)
  final bool showPhone;
  final bool showColor;
  final bool showPassword;
  final bool showPattern;
  final bool showImei;
  final bool showCondition;
  final bool showAccessories;
  final bool showNotes;
  final bool showSignature;
  final bool showBarcode;
  final bool showWarranty;
  final bool showQrCode; // مُفعّل افتراضياً بعد نشر صفحة التتبع

  // نصوص إخلاء المسؤولية
  final String disclaimer1;
  final String disclaimer2;

  const ThermalPrintConfig({
    this.paperWidthMm = 72.0,
    this.marginTopMm = 0.5,
    this.marginBottomMm = 1.0,
    this.marginLeftMm = 1.5,
    this.marginRightMm = 3.5,
    this.fontScale = 0.90,
    this.lineHeight = 0.85,
    this.rowSpacing = 0.0,
    this.showPhone = true,
    this.showColor = true,
    this.showPassword = true,
    this.showPattern = true,
    this.showImei = true,
    this.showCondition = true,
    this.showAccessories = true,
    this.showNotes = true,
    this.showSignature = true,
    this.showBarcode = true,
    this.showWarranty = true,
    this.showQrCode = true,
    this.disclaimer1 = 'المركز غير مسؤول عن الملحقات غير المسجلة بالإيصال.',
    this.disclaimer2 =
        'المركز غير مسؤول عن أي أعطال أخرى غير المثبتة بالإيصال.',
  });

  ThermalPrintConfig copyWith({
    double? paperWidthMm,
    double? marginTopMm,
    double? marginBottomMm,
    double? marginLeftMm,
    double? marginRightMm,
    double? fontScale,
    double? lineHeight,
    double? rowSpacing,
    bool? showPhone,
    bool? showColor,
    bool? showPassword,
    bool? showPattern,
    bool? showImei,
    bool? showCondition,
    bool? showAccessories,
    bool? showNotes,
    bool? showSignature,
    bool? showBarcode,
    bool? showWarranty,
    bool? showQrCode,
    String? disclaimer1,
    String? disclaimer2,
  }) {
    return ThermalPrintConfig(
      paperWidthMm: paperWidthMm ?? this.paperWidthMm,
      marginTopMm: marginTopMm ?? this.marginTopMm,
      marginBottomMm: marginBottomMm ?? this.marginBottomMm,
      marginLeftMm: marginLeftMm ?? this.marginLeftMm,
      marginRightMm: marginRightMm ?? this.marginRightMm,
      fontScale: fontScale ?? this.fontScale,
      lineHeight: lineHeight ?? this.lineHeight,
      rowSpacing: rowSpacing ?? this.rowSpacing,
      showPhone: showPhone ?? this.showPhone,
      showColor: showColor ?? this.showColor,
      showPassword: showPassword ?? this.showPassword,
      showPattern: showPattern ?? this.showPattern,
      showImei: showImei ?? this.showImei,
      showCondition: showCondition ?? this.showCondition,
      showAccessories: showAccessories ?? this.showAccessories,
      showNotes: showNotes ?? this.showNotes,
      showSignature: showSignature ?? this.showSignature,
      showBarcode: showBarcode ?? this.showBarcode,
      showWarranty: showWarranty ?? this.showWarranty,
      showQrCode: showQrCode ?? this.showQrCode,
      disclaimer1: disclaimer1 ?? this.disclaimer1,
      disclaimer2: disclaimer2 ?? this.disclaimer2,
    );
  }

  Map<String, dynamic> toJson() => {
        'paperWidthMm': paperWidthMm,
        'marginTopMm': marginTopMm,
        'marginBottomMm': marginBottomMm,
        'marginLeftMm': marginLeftMm,
        'marginRightMm': marginRightMm,
        'fontScale': fontScale,
        'lineHeight': lineHeight,
        'rowSpacing': rowSpacing,
        'showPhone': showPhone,
        'showColor': showColor,
        'showPassword': showPassword,
        'showPattern': showPattern,
        'showImei': showImei,
        'showCondition': showCondition,
        'showAccessories': showAccessories,
        'showNotes': showNotes,
        'showSignature': showSignature,
        'showBarcode': showBarcode,
        'showWarranty': showWarranty,
        'showQrCode': showQrCode,
        'disclaimer1': disclaimer1,
        'disclaimer2': disclaimer2,
      };

  factory ThermalPrintConfig.fromJson(Map<String, dynamic> json) {
    return ThermalPrintConfig(
      paperWidthMm: (json['paperWidthMm'] as num?)?.toDouble() ?? 72.0,
      marginTopMm: (json['marginTopMm'] as num?)?.toDouble() ?? 0.5,
      marginBottomMm: (json['marginBottomMm'] as num?)?.toDouble() ?? 1.0,
      marginLeftMm: (json['marginLeftMm'] as num?)?.toDouble() ?? 1.5,
      marginRightMm: (json['marginRightMm'] as num?)?.toDouble() ?? 3.5,
      fontScale: (json['fontScale'] as num?)?.toDouble() ?? 0.90,
      lineHeight: (json['lineHeight'] as num?)?.toDouble() ?? 0.85,
      rowSpacing: (json['rowSpacing'] as num?)?.toDouble() ?? 0.0,
      showPhone: json['showPhone'] as bool? ?? true,
      showColor: json['showColor'] as bool? ?? true,
      showPassword: json['showPassword'] as bool? ?? true,
      showPattern: json['showPattern'] as bool? ?? true,
      showImei: json['showImei'] as bool? ?? true,
      showCondition: json['showCondition'] as bool? ?? true,
      showAccessories: json['showAccessories'] as bool? ?? true,
      showNotes: json['showNotes'] as bool? ?? true,
      showSignature: json['showSignature'] as bool? ?? true,
      showBarcode: json['showBarcode'] as bool? ?? true,
      showWarranty: json['showWarranty'] as bool? ?? true,
      showQrCode: json['showQrCode'] as bool? ?? true,
      disclaimer1: json['disclaimer1'] as String? ??
          'المركز غير مسؤول عن الملحقات غير المسجلة بالإيصال.',
      disclaimer2: json['disclaimer2'] as String? ??
          'المركز غير مسؤول عن أي أعطال أخرى غير المثبتة بالإيصال.',
    );
  }
}

class ThermalReceiptPrinter {
  ThermalReceiptPrinter._();

  static const String _configKey = 'thermal_print_config_v1';
  static const String _bottomMarginKey = 'thermal_receipt_bottom_margin_mm';
  static const double defaultBottomMarginMm = 1.0;
  static const String _selectedPrinterKey = 'thermal_receipt_printer_name';

  static Future<ThermalPrintConfig> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_configKey);
    if (raw == null || raw.isEmpty) {
      final legacyBottom =
          prefs.getDouble(_bottomMarginKey) ?? defaultBottomMarginMm;
      return ThermalPrintConfig(marginBottomMm: legacyBottom);
    }
    try {
      return ThermalPrintConfig.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return const ThermalPrintConfig();
    }
  }

  static Future<void> saveConfig(ThermalPrintConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_configKey, jsonEncode(config.toJson()));
    await prefs.setDouble(_bottomMarginKey, config.marginBottomMm);
  }

  static Future<double> getBottomMarginMm() async {
    final cfg = await loadConfig();
    return cfg.marginBottomMm;
  }

  static Future<void> setBottomMarginMm(double value) async {
    final cfg = await loadConfig();
    await saveConfig(cfg.copyWith(marginBottomMm: value.clamp(0.0, 30.0)));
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

  /// طباعة إيصال استلام الصيانة باستخدام إعدادات الطباعة المحفوظة
  static Future<void> printRepairReceipt({
    required Receipt receipt,
    AppSettings? settings,
    bool isCommercial = false,
    bool centerOnly = false,
  }) async {
    try {
      final cfg = await loadConfig();
      final fontRegular = await PdfGoogleFonts.cairoRegular();
      final fontBold = await PdfGoogleFonts.cairoBold();

      final rawShopName = settings?.shopName?.trim();
      final shopName = (rawShopName != null && rawShopName.isNotEmpty)
          ? rawShopName
          : 'بودى جروب';
      final shopPhone = settings?.shopPhone?.trim() ?? '';
      final shopAddress = settings?.shopAddress?.trim() ?? '';
      final terms = settings?.termsConditions?.trim() ?? '';

      final doc = pw.Document();

      final pageFormat = PdfPageFormat(
        cfg.paperWidthMm * PdfPageFormat.mm,
        double.infinity,
        marginTop: cfg.marginTopMm * PdfPageFormat.mm,
        marginBottom: cfg.marginBottomMm * PdfPageFormat.mm,
        marginLeft: cfg.marginLeftMm * PdfPageFormat.mm,
        marginRight: cfg.marginRightMm * PdfPageFormat.mm,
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
      final fs = cfg.fontScale;
      final lh = cfg.lineHeight;

      // ═══════════════════════════════════════════════════════════
      // الصفحة الأولى: نسخة المركز (مضغوطة وقصيرة)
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
                      fontSize: 12.0 * fs,
                      fontWeight: pw.FontWeight.bold,
                      height: lh,
                    ),
                  ),
                ),
                pw.SizedBox(height: 0.4),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(vertical: 0.4),
                  color: PdfColors.black,
                  child: pw.Center(
                    child: pw.Text(
                      isCommercial ? 'نسخة المركز (تجاري)' : 'نسخة المركز',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 8.6 * fs,
                        fontWeight: pw.FontWeight.bold,
                        height: lh,
                      ),
                    ),
                  ),
                ),
                pw.SizedBox(height: 0.4),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      '#${receipt.receiptNumber}',
                      textDirection: pw.TextDirection.ltr,
                      style: pw.TextStyle(
                        fontSize: 9.8 * fs,
                        fontWeight: pw.FontWeight.bold,
                        height: lh,
                      ),
                    ),
                    pw.Text(
                      dateStr,
                      style: pw.TextStyle(fontSize: 7.6 * fs, height: lh),
                    ),
                  ],
                ),
                pw.Divider(thickness: 0.5, height: 1.0),
                _kvRow('العميل:', receipt.customerName,
                    cfg: cfg, compact: true),
                if (cfg.showPhone && receipt.customerPhone?.isNotEmpty == true)
                  _kvRow('تليفون:', receipt.customerPhone!,
                      cfg: cfg, compact: true),
                _kvRow('الجهاز:', receipt.deviceFullName,
                    cfg: cfg, compact: true),
                if (cfg.showColor && receipt.deviceColor?.isNotEmpty == true)
                  _kvRow('اللون:', receipt.deviceColor!,
                      cfg: cfg, compact: true),
                if (cfg.showPassword &&
                    receipt.devicePassword?.isNotEmpty == true)
                  _kvRow('القفل:', receipt.devicePassword!,
                      cfg: cfg, compact: true),
                if (cfg.showPattern &&
                    receipt.lockPatternImage?.isNotEmpty == true)
                  _kvRow('النمط:', receipt.lockPatternImage!,
                      cfg: cfg, compact: true),
                if (cfg.showImei && receipt.deviceImei?.isNotEmpty == true)
                  _kvRow('IMEI:', receipt.deviceImei!, cfg: cfg, compact: true),
                if (cfg.showCondition &&
                    receipt.conditionNotes?.isNotEmpty == true)
                  _kvRow('الحالة:', receipt.conditionNotes!,
                      cfg: cfg, compact: true),
                _kvRow('الأعطال:', issuesText, cfg: cfg, compact: true),
                if (cfg.showAccessories)
                  _kvRow('الملحقات:', accText, cfg: cfg, compact: true),
                if (cfg.showNotes && receipt.notes?.isNotEmpty == true)
                  _kvRow('ملاحظات:', receipt.notes!, cfg: cfg, compact: true),
                pw.Divider(thickness: 0.5, height: 1.0),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'الإجمالي: ${receipt.total.toStringAsFixed(0)}',
                      style: pw.TextStyle(
                        fontSize: 8.6 * fs,
                        fontWeight: pw.FontWeight.bold,
                        height: lh,
                      ),
                    ),
                    pw.Text(
                      'عربون: ${receipt.deposit.toStringAsFixed(0)}',
                      style: pw.TextStyle(fontSize: 8.2 * fs, height: lh),
                    ),
                    pw.Text(
                      'متبقي: ${receipt.remainingAmount.toStringAsFixed(0)}',
                      style: pw.TextStyle(
                        fontSize: 8.6 * fs,
                        fontWeight: pw.FontWeight.bold,
                        height: lh,
                      ),
                    ),
                  ],
                ),
                if (cfg.showSignature && !isCommercial) ...[
                  pw.SizedBox(height: 0.8),
                  pw.Text(
                    'توقيع العميل: ...........................',
                    style: pw.TextStyle(fontSize: 7.6 * fs, height: lh),
                  ),
                ],
                pw.SizedBox(height: 0.2),
              ],
            );
          },
        ),
      );

      // ═══════════════════════════════════════════════════════════
      // الصفحة الثانية: كعب استلام العميل (في الإيصال العادي فقط)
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
                        fontSize: 12.5 * fs,
                        fontWeight: pw.FontWeight.bold,
                        height: lh,
                      ),
                    ),
                  ),
                  if (shopPhone.isNotEmpty)
                    pw.Center(
                      child: pw.Text(
                        'للاستعلام: $shopPhone',
                        style: pw.TextStyle(fontSize: 8.2 * fs, height: lh),
                      ),
                    ),
                  if (shopAddress.isNotEmpty)
                    pw.Center(
                      child: pw.Text(
                        shopAddress,
                        style: pw.TextStyle(fontSize: 7.6 * fs, height: lh),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                  pw.SizedBox(height: 0.6),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(vertical: 0.5),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(width: 0.7),
                    ),
                    child: pw.Center(
                      child: pw.Text(
                        'كعب استلام العميل',
                        style: pw.TextStyle(
                          fontSize: 9.0 * fs,
                          fontWeight: pw.FontWeight.bold,
                          height: lh,
                        ),
                      ),
                    ),
                  ),
                  if (cfg.showBarcode && receipt.receiptNumber.isNotEmpty) ...[
                    pw.SizedBox(height: 0.6),
                    pw.Center(
                      child: pw.BarcodeWidget(
                        barcode: pw.Barcode.code128(),
                        data: receipt.receiptNumber,
                        width: 90,
                        height: 11,
                        drawText: true,
                        textStyle: pw.TextStyle(
                          fontSize: 8.0 * fs,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                  pw.SizedBox(height: 0.6),
                  _kvRow('العميل:', receipt.customerName, cfg: cfg),
                  _kvRow('الجهاز:', receipt.deviceFullName, cfg: cfg),
                  _kvRow('العطل:', issuesText, cfg: cfg),
                  if (cfg.showAccessories)
                    _kvRow('الملحقات:', accText, cfg: cfg),
                  _kvRow(
                    'الإجمالي:',
                    '${receipt.total.toStringAsFixed(0)} ج.م',
                    cfg: cfg,
                  ),
                  _kvRow(
                    'العربون:',
                    '${receipt.deposit.toStringAsFixed(0)} ج.م',
                    cfg: cfg,
                  ),
                  _kvRow(
                    'المتبقي:',
                    '${receipt.remainingAmount.toStringAsFixed(0)} ج.م',
                    cfg: cfg,
                    bold: true,
                  ),
                  if (cfg.showWarranty && receipt.warrantyDays > 0)
                    _kvRow('الضمان:', '${receipt.warrantyDays} يوم', cfg: cfg),
                  _kvRow('التاريخ:', dateStr, cfg: cfg),
                  if (cfg.showQrCode) ...[
                    pw.SizedBox(height: 1.5),
                    pw.Center(
                      child: pw.BarcodeWidget(
                        barcode: pw.Barcode.qrCode(),
                        data: trackUrl,
                        width: 58,
                        height: 58,
                      ),
                    ),
                    pw.SizedBox(height: 0.6),
                    pw.Center(
                      child: pw.Text(
                        'امسح لمتابعة جهازك',
                        style: pw.TextStyle(
                          fontSize: 7.8 * fs,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                  if (cfg.disclaimer1.trim().isNotEmpty ||
                      cfg.disclaimer2.trim().isNotEmpty) ...[
                    pw.SizedBox(height: 0.8),
                    pw.Container(
                      padding: const pw.EdgeInsets.all(1.5),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(width: 0.6),
                        borderRadius: const pw.BorderRadius.all(
                          pw.Radius.circular(2.0),
                        ),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.center,
                        children: [
                          if (cfg.disclaimer1.trim().isNotEmpty)
                            pw.Text(
                              '• ${cfg.disclaimer1.trim()}',
                              style: pw.TextStyle(
                                fontSize: 7.4 * fs,
                                fontWeight: pw.FontWeight.bold,
                                height: 1.0,
                              ),
                              textAlign: pw.TextAlign.center,
                            ),
                          if (cfg.disclaimer2.trim().isNotEmpty) ...[
                            pw.SizedBox(height: 0.4),
                            pw.Text(
                              '• ${cfg.disclaimer2.trim()}',
                              style: pw.TextStyle(
                                fontSize: 7.4 * fs,
                                fontWeight: pw.FontWeight.bold,
                                height: 1.0,
                              ),
                              textAlign: pw.TextAlign.center,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  if (terms.isNotEmpty) ...[
                    pw.SizedBox(height: 0.6),
                    pw.Text(
                      terms,
                      style: pw.TextStyle(fontSize: 7.2 * fs, height: 1.0),
                      textAlign: pw.TextAlign.center,
                    ),
                  ],
                  pw.SizedBox(height: 0.4),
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
    required ThermalPrintConfig cfg,
    bool bold = false,
    bool compact = false,
  }) {
    final fontSize = (compact ? 8.8 : 8.6) * cfg.fontScale;
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(
        vertical: compact ? cfg.rowSpacing : (cfg.rowSpacing + 0.1),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.SizedBox(
            width: compact ? 44 : 48,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: fontSize,
                fontWeight: pw.FontWeight.bold,
                height: cfg.lineHeight,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: fontSize,
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                height: cfg.lineHeight,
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
