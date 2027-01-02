import 'package:url_launcher/url_launcher.dart';

class WhatsAppService {
  static String formatEgyptPhone(String rawPhone) {
    final digits = rawPhone.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('20') && digits.length >= 12) return digits;
    if (digits.startsWith('01') && digits.length == 11) return '2$digits';
    if (digits.startsWith('1') && digits.length == 10) return '20$digits';
    return digits;
  }

  static String buildIntakeMessage({
    required String shopName,
    String? shopPhone,
    String? responsibleName,
    required String customerName,
    required String ticketNumber,
    required String deviceModel,
    required String issueDescription,
    double? estimatedCost,
    String? notes,
    String? trackingUrl,
  }) {
    final lines = <String>[
      'السلام عليكم أستاذ/ $customerName',
      'تم استلام جهازك بنجاح في $shopName',
      '',
      'رقم الإيصال: $ticketNumber',
      'الجهاز: $deviceModel',
      'العطل المسجّل: $issueDescription',
    ];

    if (estimatedCost != null && estimatedCost > 0) {
      lines.add('التكلفة المتوقعة: ${estimatedCost.toStringAsFixed(0)} ج.م');
    }
    if (notes != null && notes.trim().isNotEmpty) {
      lines.add('ملاحظات: ${notes.trim()}');
    }
    if (trackingUrl != null && trackingUrl.trim().isNotEmpty) {
      lines.addAll([
        '',
        'لمتابعة حالة جهازك أولاً بأول:',
        trackingUrl.trim(),
      ]);
    }

    lines.add('');
    if (shopPhone != null && shopPhone.trim().isNotEmpty) {
      lines.add('للاستفسار والمتابعة (هاتف / واتساب): ${shopPhone.trim()}');
    }
    if (responsibleName != null && responsibleName.trim().isNotEmpty) {
      lines.add('المهندس المسؤول: ${responsibleName.trim()}');
    }
    lines.add('شكراً لثقتك بنا!');

    return lines.join('\n');
  }

  static Future<bool> sendIntakeMessage({
    required String shopName,
    String? shopPhone,
    String? responsibleName,
    required String customerPhone,
    required String customerName,
    required String ticketNumber,
    required String deviceModel,
    required String issueDescription,
    double? estimatedCost,
    String? notes,
    String? trackingUrl,
  }) async {
    final formatted = formatEgyptPhone(customerPhone);
    if (formatted.isEmpty) return false;

    final message = buildIntakeMessage(
      shopName: shopName,
      shopPhone: shopPhone,
      responsibleName: responsibleName,
      customerName: customerName,
      ticketNumber: ticketNumber,
      deviceModel: deviceModel,
      issueDescription: issueDescription,
      estimatedCost: estimatedCost,
      notes: notes,
      trackingUrl: trackingUrl,
    );

    final uri = Uri.parse(
      'https://wa.me/$formatted?text=${Uri.encodeComponent(message)}',
    );
    if (await canLaunchUrl(uri)) {
      return launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    return false;
  }
}
