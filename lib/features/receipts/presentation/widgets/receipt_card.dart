// lib/features/receipts/presentation/widgets/receipt_card.dart

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thermal_receipt_printer.dart';
import '../../../../services/print_queue_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/receipt.dart';

/// ═══════════════════════════════════════════════════════════
/// ReceiptCard — كارت إيصال مُبسّط (3 سطور مرتبة + المسطرة التفاعلية)
/// ═══════════════════════════════════════════════════════════
class ReceiptCard extends ConsumerWidget {
  const ReceiptCard({
    super.key,
    required this.receipt,
    this.onTap,
    this.onLongPress,
    this.onStatusChanged,
  });

  final Receipt receipt;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final ValueChanged<ReceiptStatus>? onStatusChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // ألوان هادئة ومريحة للعين متناسقة مع صفحة التتبع
    final cardBg =
        isDark ? const Color(0xFF1E242B) : const Color(0xFFFBFDFD);
    final borderColor = receipt.isDelayed
        ? const Color(0xFFE07A7A).withValues(alpha: 0.6)
        : (isDark ? const Color(0xFF2E3742) : const Color(0xFFE2E8F0));

    final hasPhone = receipt.customerPhone?.trim().isNotEmpty == true;
    final remaining = receipt.remainingAmount;
    final isPaid = receipt.total > 0 && remaining <= 0;

    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          padding: const EdgeInsets.all(AppSizes.spaceSmMd),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radiusLg),
            border: Border.all(
              color: borderColor,
              width: receipt.isDelayed ? 1.4 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ═══ السطر 1: اسم العميل + رقم الإيصال + المبلغ المتبقي ═══
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            receipt.customerName.isEmpty
                                ? 'بدون اسم'
                                : receipt.customerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '#${receipt.receiptNumber.isEmpty ? "-" : receipt.receiptNumber}',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (receipt.total > 0 || receipt.deposit > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isPaid
                            ? const Color(0xFF2D8A68).withValues(alpha: 0.14)
                            : const Color(0xFFC85A5A).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isPaid
                            ? 'خالص'
                            : CurrencyFormatter.format(remaining),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: isPaid
                              ? (isDark
                                  ? const Color(0xFF52B788)
                                  : const Color(0xFF2D8A68))
                              : (isDark
                                  ? const Color(0xFFE07A7A)
                                  : const Color(0xFFC85A5A)),
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 6),

              // ═══ السطر 2: نوع الجهاز + العطل المختصر + (متأخر) ═══
              Row(
                children: [
                  Icon(
                    Icons.smartphone_outlined,
                    size: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      _deviceAndIssueSummary(receipt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (receipt.isDelayed) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE07A7A).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'متأخر',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFC85A5A),
                        ),
                      ),
                    ),
                  ],
                ],
              ),

              const SizedBox(height: 10),

              // ═══ السطر 3: المسطرة التفاعلية + زرار واتساب + زرار طباعة ═══
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: _QuickStatusRuler(
                      currentStatus: receipt.status,
                      isDark: isDark,
                      onStatusChanged: onStatusChanged,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _MiniIconButton(
                        tooltip: 'مراسلة واتساب',
                        icon: Icons.chat_outlined,
                        color: const Color(0xFF25D366),
                        onTap: hasPhone ? () => _openWhatsApp(receipt) : null,
                      ),
                      const SizedBox(height: 4),
                      _MiniIconButton(
                        tooltip: 'طباعة نسخة المركز',
                        icon: Icons.print_outlined,
                        color: isDark
                            ? const Color(0xFF7BB7D4)
                            : const Color(0xFF3A7CA5),
                        onTap: () => showQuickPrintSheet(
                          context: context,
                          ref: ref,
                          receipt: receipt,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _deviceAndIssueSummary(Receipt r) {
    final parts = <String>[];
    if (r.deviceBrand?.isNotEmpty == true) parts.add(r.deviceBrand!);
    if (r.deviceModel?.isNotEmpty == true) parts.add(r.deviceModel!);
    final deviceName = parts.isNotEmpty
        ? parts.join(' ')
        : (r.deviceType?.isNotEmpty == true ? r.deviceType! : 'جهاز');

    if (r.issues.isEmpty) return deviceName;
    final firstIssue = r.issues.first.title.trim();
    if (r.issues.length == 1) return '$deviceName • $firstIssue';
    return '$deviceName • $firstIssue (+${r.issues.length - 1})';
  }

  Future<void> _openWhatsApp(Receipt r) async {
    final raw = (r.customerPhone ?? '').replaceAll(RegExp(r'\D'), '');
    if (raw.isEmpty) return;
    final phone = raw.startsWith('0') ? '2$raw' : raw;
    final uri = Uri.parse(
      'https://wa.me/$phone?text=${Uri.encodeComponent('مرحباً ${r.customerName}، بخصوص جهازك (${_deviceAndIssueSummary(r)}) — إيصال رقم ${r.receiptNumber}')}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class _MiniIconButton extends StatelessWidget {
  const _MiniIconButton({
    required this.tooltip,
    required this.icon,
    required this.color,
    this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final c = enabled ? color : color.withValues(alpha: 0.3);

    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 30,
          height: 26,
          decoration: BoxDecoration(
            color: c.withValues(alpha: enabled ? 0.14 : 0.06),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 15, color: c),
        ),
      ),
    );
  }
}

/// ═══════════════════════════════════════════════════════════
/// الطباعة السريعة (تكة واحدة = نسخة المركز فقط فوراً)
/// ═══════════════════════════════════════════════════════════
Future<void> showQuickPrintSheet({
  required BuildContext context,
  required WidgetRef ref,
  required Receipt receipt,
}) async {
  final settings = ref.read(appSettingsNotifierProvider).valueOrNull;

  if (!kIsWeb && Platform.isWindows) {
    await ThermalReceiptPrinter.printRepairReceipt(
      receipt: receipt,
      settings: settings,
      isCommercial: false,
      centerOnly: true,
    );
  } else {
    final workshopId = ref.read(authProvider).valueOrNull?.tenant?.id;
    if (workshopId == null || workshopId.isEmpty) return;

    await PrintQueueService().sendPrintJob(
      workshopId: workshopId,
      receiptType: 'center',
      payload: receipt.toJson(),
    );

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم إرسال نسخة المركز للكمبيوتر'),
          backgroundColor: Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

// ═══════════════════════════════════════════════════════════
//  QUICK STATUS RULER — المسطرة التفاعلية (4 نقاط)
// ═══════════════════════════════════════════════════════════

class _QuickStatusRuler extends StatelessWidget {
  const _QuickStatusRuler({
    required this.currentStatus,
    required this.isDark,
    this.onStatusChanged,
  });

  final ReceiptStatus currentStatus;
  final bool isDark;
  final ValueChanged<ReceiptStatus>? onStatusChanged;

  @override
  Widget build(BuildContext context) {
    final steps = <_RulerStep>[
      const _RulerStep(
        status: ReceiptStatus.received,
        label: 'استلام',
        icon: Icons.inbox_outlined,
        activeColor: Color(0xFF4A8FB5),
      ),
      const _RulerStep(
        status: ReceiptStatus.inProgress,
        label: 'جاري',
        icon: Icons.build_circle_outlined,
        activeColor: Color(0xFF3A7CA5),
      ),
      const _RulerStep(
        status: ReceiptStatus.ready,
        label: 'جاهز',
        icon: Icons.check_circle_outline,
        activeColor: Color(0xFF2D8A68),
      ),
      const _RulerStep(
        status: ReceiptStatus.delivered,
        label: 'تسليم',
        icon: Icons.verified_outlined,
        activeColor: Color(0xFF1F6E54),
      ),
    ];

    final isWaiting = currentStatus == ReceiptStatus.waitingParts;
    int activeIndex = steps.indexWhere((s) => s.status == currentStatus);
    if (isWaiting) {
      activeIndex = 1;
    }

    final trackInactive =
        isDark ? const Color(0xFF333D48) : const Color(0xFFE2E8F0);
    final activeColor = isWaiting
        ? const Color(0xFFD9822B)
        : (activeIndex >= 0
            ? steps[activeIndex].activeColor
            : const Color(0xFF4A8FB5));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF161B21).withValues(alpha: 0.6)
            : const Color(0xFFF4F7FA),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color:
              isDark ? const Color(0xFF2A333D) : const Color(0xFFE6ECF2),
        ),
      ),
      child: Row(
        children: List.generate(steps.length * 2 - 1, (index) {
          if (index.isOdd) {
            final leftStepIndex = index ~/ 2;
            final isPassed = activeIndex > leftStepIndex;
            return Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                height: 2.5,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: isPassed ? activeColor : trackInactive,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          }

          final stepIdx = index ~/ 2;
          final step = steps[stepIdx];
          final isCurrent = stepIdx == activeIndex;
          final isDone = activeIndex > stepIdx;
          final displayLabel =
              (isWaiting && stepIdx == 1) ? 'بانتظار قطعة' : step.label;

          final dotColor = isCurrent
              ? activeColor
              : (isDone ? activeColor.withValues(alpha: 0.75) : trackInactive);

          return InkWell(
            onTap: onStatusChanged != null
                ? () => onStatusChanged!(step.status)
                : null,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: isCurrent ? 24 : 18,
                    height: isCurrent ? 24 : 18,
                    decoration: BoxDecoration(
                      color: isCurrent || isDone
                          ? dotColor
                          : (isDark ? const Color(0xFF232A32) : Colors.white),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: dotColor,
                        width: isCurrent ? 2 : 1.5,
                      ),
                    ),
                    child: Icon(
                      isCurrent && isWaiting
                          ? Icons.hourglass_bottom_rounded
                          : step.icon,
                      size: isCurrent ? 13 : 11,
                      color: isCurrent || isDone
                          ? Colors.white
                          : (isDark
                              ? const Color(0xFF64748B)
                              : const Color(0xFF94A3B8)),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    displayLabel,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight:
                          isCurrent ? FontWeight.w700 : FontWeight.w500,
                      color: isCurrent
                          ? activeColor
                          : (isDark
                              ? const Color(0xFF94A3B8)
                              : const Color(0xFF64748B)),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _RulerStep {
  const _RulerStep({
    required this.status,
    required this.label,
    required this.icon,
    required this.activeColor,
  });

  final ReceiptStatus status;
  final String label;
  final IconData icon;
  final Color activeColor;
}