// lib/core/utils/whatsapp_receipt_helper.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../features/receipts/data/models/receipt.dart';
import '../../features/settings/data/models/app_settings.dart';

enum ReceiptWhatsappTemplateType {
  autoByStatus,
  welcome,
  statusUpdate,
  ready,
  delivered,
  reminder,
  warranty,
}

class WhatsappReceiptHelper {
  WhatsappReceiptHelper._();

  static const String trackBaseUrl =
      'https://mohamedsaad991311-oss.github.io/takka-track/';

  /// تنسيق رقم الموبايل المصري لرابط wa.me (مثال: 01012345678 -> 201012345678)
  static String formatPhoneForWhatsapp(String phone) {
    var digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('00')) {
      digits = digits.substring(2);
    } else if (digits.startsWith('0') && digits.length == 11) {
      digits = '2$digits';
    }
    return digits;
  }

  static String buildTrackUrl(Receipt receipt) {
    if (receipt.receiptNumber.isNotEmpty) {
      return '$trackBaseUrl?code=${Uri.encodeComponent(receipt.receiptNumber)}';
    }
    if (receipt.customerPhone != null && receipt.customerPhone!.isNotEmpty) {
      return '$trackBaseUrl?code=${Uri.encodeComponent(receipt.customerPhone!)}';
    }
    return trackBaseUrl;
  }

  /// بناء نص الرسالة حسب نوع القالب أو حالة الإيصال الحالية
  static String buildMessage({
    required Receipt receipt,
    AppSettings? settings,
    ReceiptWhatsappTemplateType type = ReceiptWhatsappTemplateType.autoByStatus,
  }) {
    final activeSettings = settings ?? AppSettings.empty;
    final templates = activeSettings.whatsappTemplates;

    var resolvedType = type;
    if (resolvedType == ReceiptWhatsappTemplateType.autoByStatus) {
      switch (receipt.status) {
        case ReceiptStatus.received:
          resolvedType = ReceiptWhatsappTemplateType.welcome;
          break;
        case ReceiptStatus.ready:
          resolvedType = ReceiptWhatsappTemplateType.ready;
          break;
        case ReceiptStatus.delivered:
          resolvedType = ReceiptWhatsappTemplateType.delivered;
          break;
        default:
          resolvedType = ReceiptWhatsappTemplateType.statusUpdate;
      }
    }

    String rawTemplate;
    switch (resolvedType) {
      case ReceiptWhatsappTemplateType.welcome:
        rawTemplate = templates.welcome;
        break;
      case ReceiptWhatsappTemplateType.ready:
        rawTemplate = templates.ready;
        break;
      case ReceiptWhatsappTemplateType.delivered:
        rawTemplate = templates.delivered;
        break;
      case ReceiptWhatsappTemplateType.reminder:
        rawTemplate = templates.reminder;
        break;
      case ReceiptWhatsappTemplateType.warranty:
        rawTemplate = templates.warranty;
        break;
      case ReceiptWhatsappTemplateType.statusUpdate:
      case ReceiptWhatsappTemplateType.autoByStatus:
        rawTemplate = templates.statusUpdate;
        break;
    }

    final remaining = receipt.remainingAmount > 0
        ? receipt.remainingAmount.toStringAsFixed(0)
        : receipt.total.toStringAsFixed(0);
    final currency =
        activeSettings.currency == 'EGP' ? 'ج.م' : activeSettings.currency;

    final warrantyEnd = receipt.warrantyEndDate;
    final warrantyEndStr = warrantyEnd != null
        ? '${warrantyEnd.year}/${warrantyEnd.month.toString().padLeft(2, '0')}/${warrantyEnd.day.toString().padLeft(2, '0')}'
        : '${receipt.warrantyDays} يوم';

    final filled = activeSettings.fillTemplate(rawTemplate, {
      'customer_name': receipt.customerName,
      'shop_name': (activeSettings.shopName?.trim().isNotEmpty == true)
          ? activeSettings.shopName!.trim()
          : 'مركز الصيانة',
      'device_name': receipt.deviceFullName,
      'receipt_number': receipt.receiptNumber,
      'tracking_url': buildTrackUrl(receipt),
      'status': receipt.status.labelAr,
      'amount': '$remaining $currency',
      'notes': receipt.notes?.trim() ?? '',
      'warranty_end': warrantyEndStr,
    });

    return filled.trim();
  }

  /// فتح واتساب مباشرة برسالة القالب المحدد
  static Future<void> sendTemplate({
    required BuildContext context,
    required Receipt receipt,
    AppSettings? settings,
    ReceiptWhatsappTemplateType type = ReceiptWhatsappTemplateType.autoByStatus,
  }) async {
    final message = buildMessage(
      receipt: receipt,
      settings: settings,
      type: type,
    );

    final phone = receipt.customerPhone?.trim() ?? '';
    if (phone.isNotEmpty) {
      final cleanPhone = formatPhoneForWhatsapp(phone);
      final encoded = Uri.encodeComponent(message);
      final waUri = Uri.parse('https://wa.me/$cleanPhone?text=$encoded');

      try {
        final launched = await launchUrl(
          waUri,
          mode: LaunchMode.externalApplication,
        );
        if (launched) return;
      } catch (_) {}
    }

    await Clipboard.setData(ClipboardData(text: message));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          phone.isEmpty
              ? 'لا يوجد رقم للعميل — تم نسخ نص الرسالة'
              : 'تم نسخ نص الرسالة (تعذر فتح واتساب تلقائياً)',
        ),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// قائمة سريعة لاختيار أي قالب واتساب وإرساله فوراً
  static Future<void> showTemplatePicker({
    required BuildContext context,
    required Receipt receipt,
    AppSettings? settings,
  }) async {
    final options = [
      (
        ReceiptWhatsappTemplateType.autoByStatus,
        'إرسال تلقائي حسب الحالة (${receipt.status.labelAr})',
        Icons.bolt,
        const Color(0xFF10B981),
      ),
      (
        ReceiptWhatsappTemplateType.welcome,
        'قالب الاستلام + رابط التتبع',
        Icons.login,
        const Color(0xFF3B82F6),
      ),
      (
        ReceiptWhatsappTemplateType.statusUpdate,
        'قالب تحديث حالة الصيانة',
        Icons.sync,
        const Color(0xFF8B5CF6),
      ),
      (
        ReceiptWhatsappTemplateType.ready,
        'قالب الجهاز جاهز للتسليم + المبلغ المطلوب',
        Icons.check_circle_outline,
        const Color(0xFF059669),
      ),
      (
        ReceiptWhatsappTemplateType.delivered,
        'قالب الشكر بعد التسليم',
        Icons.volunteer_activism,
        const Color(0xFF0EA5E9),
      ),
      (
        ReceiptWhatsappTemplateType.reminder,
        'قالب تذكير العميل بالاستلام',
        Icons.notifications_active_outlined,
        const Color(0xFFF59E0B),
      ),
      (
        ReceiptWhatsappTemplateType.warranty,
        'قالب بيانات الضمان',
        Icons.verified_user_outlined,
        const Color(0xFF6366F1),
      ),
    ];

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'إرسال رسالة واتساب للعميل',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                ...options.map((opt) {
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: opt.$4.withValues(alpha: 0.14),
                      child: Icon(opt.$3, color: opt.$4, size: 20),
                    ),
                    title: Text(
                      opt.$2,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      sendTemplate(
                        context: context,
                        receipt: receipt,
                        settings: settings,
                        type: opt.$1,
                      );
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }
}
