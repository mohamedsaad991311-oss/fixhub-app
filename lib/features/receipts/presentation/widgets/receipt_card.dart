// lib/features/receipts/presentation/widgets/receipt_card.dart

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thermal_receipt_printer.dart';
import '../../../../services/print_queue_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/receipt.dart';
import 'receipt_status_chip.dart';

/// ═══════════════════════════════════════════════════════════
/// ReceiptCard — كارت إيصال في القائمة (مُطوّر بالمسطرة التفاعلية + زر طباعة سريع)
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

    // ألوان هادئة ومريحة للعين
    final cardBg = isDark
        ? const Color(0xFF1E242B)
        : const Color(0xFFFBFDFD);
    final borderColor = receipt.isDelayed
        ? const Color(0xFFE07A7A).withValues(alpha: 0.55)
        : (isDark
            ? const Color(0xFF2E3742)
            : const Color(0xFFE2E8F0));

    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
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
              // ─── Header: رقم + زر طباعة سريع + متأخر + حالة + أولوية ───
              _CardHeader(
                receipt: receipt,
                scheme: scheme,
                onPrintTap: () =>
                    showQuickPrintSheet(context: context, ref: ref, receipt: receipt),
              ),

              // ─── Divider ───
              Divider(
                height: 1,
                color: borderColor.withValues(alpha: 0.6),
              ),

              // ─── Body ───
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.spaceSmMd,
                  AppSizes.spaceSm,
                  AppSizes.spaceSmMd,
                  AppSizes.spaceSm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ─── السطر 1: العميل + التليفون ───
                    Row(
                      children: [
                        Icon(
                          Icons.person_outline,
                          size: 16,
                          color: isDark
                              ? const Color(0xFF7BB7D4)
                              : const Color(0xFF3A7CA5),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            receipt.customerName.isEmpty
                                ? 'بدون اسم'
                                : receipt.customerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        if (receipt.customerPhone != null &&
                            receipt.customerPhone!.isNotEmpty)
                          Text(
                            receipt.customerPhone!,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),

                    // ─── السطر 2: الجهاز + عدد الأعطال ───
                    Row(
                      children: [
                        Icon(
                          Icons.smartphone_outlined,
                          size: 15,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _deviceLabel(receipt),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        if (receipt.issuesCount > 0) ...[
                          const SizedBox(width: 8),
                          Icon(
                            Icons.build_outlined,
                            size: 13,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${receipt.issuesCount} عطل',
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),

                    const SizedBox(height: 10),

                    // ─── السطر 3: المسطرة التفاعلية (تغيير بتكة واحدة) ───
                    _QuickStatusRuler(
                      currentStatus: receipt.status,
                      isDark: isDark,
                      onStatusChanged: onStatusChanged,
                    ),
                  ],
                ),
              ),

              // ─── Footer: السعر + المدفوع + المتبقي ───
              if (receipt.total > 0 || receipt.deposit > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.spaceSmMd,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF252D36).withValues(alpha: 0.6)
                        : const Color(0xFFF1F5F9).withValues(alpha: 0.8),
                    border: Border(
                      top: BorderSide(
                        color: borderColor.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      // الإجمالي
                      _PriceStat(
                        label: 'الإجمالي',
                        value: CurrencyFormatter.format(receipt.total),
                        color: scheme.onSurface,
                      ),
                      const SizedBox(width: AppSizes.spaceMd),
                      // المدفوع
                      if (receipt.deposit > 0)
                        _PriceStat(
                          label: 'مدفوع',
                          value: CurrencyFormatter.format(receipt.deposit),
                          color: isDark
                              ? const Color(0xFF52B788)
                              : const Color(0xFF2D8A68),
                        ),
                      const Spacer(),
                      // المتبقي
                      if (receipt.remainingAmount > 0)
                        _PriceStat(
                          label: 'متبقي',
                          value:
                              CurrencyFormatter.format(receipt.remainingAmount),
                          color: isDark
                              ? const Color(0xFFE07A7A)
                              : const Color(0xFFC85A5A),
                          alignEnd: true,
                        )
                      else if (receipt.total > 0)
                        _PriceStat(
                          label: 'الحساب',
                          value: 'خالص',
                          color: isDark
                              ? const Color(0xFF52B788)
                              : const Color(0xFF2D8A68),
                          alignEnd: true,
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _deviceLabel(Receipt r) {
    final parts = <String>[];
    if (r.deviceBrand != null && r.deviceBrand!.isNotEmpty) {
      parts.add(r.deviceBrand!);
    }
    if (r.deviceModel != null && r.deviceModel!.isNotEmpty) {
      parts.add(r.deviceModel!);
    }
    if (parts.isEmpty) {
      if (r.deviceType != null && r.deviceType!.isNotEmpty) {
        return r.deviceType!;
      }
      return 'جهاز';
    }
    return parts.join(' ');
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
      activeIndex = 1; // نفس خانة "جاري" لكن بلون برتقالي هادئ
    }

    final trackInactive = isDark
        ? const Color(0xFF333D48)
        : const Color(0xFFE2E8F0);
    final activeColor = isWaiting
        ? const Color(0xFFD9822B) // برتقالي هادئ لانتظار قطعة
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
          color: isDark
              ? const Color(0xFF2A333D)
              : const Color(0xFFE6ECF2),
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
              (isWaiting && stepIdx == 1) ? 'انتظار قطعة' : step.label;

          final dotColor = isCurrent
              ? activeColor
              : (isDone ? activeColor.withValues(alpha: 0.75) : trackInactive);

          return InkWell(
            onTap: onStatusChanged != null
                ? () => onStatusChanged!(step.status)
                : null,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: isCurrent ? 26 : 20,
                    height: isCurrent ? 26 : 20,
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
                      size: isCurrent ? 14 : 12,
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

// ═══════════════════════════════════════════════════════════
//  HEADER
// ═══════════════════════════════════════════════════════════

class _CardHeader extends StatelessWidget {
  const _CardHeader({
    required this.receipt,
    required this.scheme,
    required this.onPrintTap,
  });

  final Receipt receipt;
  final ColorScheme scheme;
  final VoidCallback onPrintTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.spaceSmMd,
        vertical: AppSizes.spaceSm,
      ),
      child: Row(
        children: [
          // رقم الإيصال
          Expanded(
            child: Row(
              children: [
                Icon(
                  Icons.receipt_long_outlined,
                  size: 14,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    receipt.receiptNumber.isEmpty
                        ? 'بدون رقم'
                        : receipt.receiptNumber,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),

          // زر طباعة سريع مباشر من القائمة
          IconButton(
            tooltip: 'طباعة نسخة المركز',
            onPressed: onPrintTap,
            icon: const Icon(Icons.print_outlined, size: 18),
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            style: IconButton.styleFrom(
              foregroundColor: scheme.secondary,
              backgroundColor: scheme.secondary.withValues(alpha: 0.12),
            ),
          ),
          const SizedBox(width: 6),

          // Badge متأخر
          if (receipt.isDelayed) ...[
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFE07A7A).withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(AppSizes.radiusSm),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.warning_amber_outlined,
                    size: 12,
                    color: Color(0xFFC85A5A),
                  ),
                  SizedBox(width: 3),
                  Text(
                    'متأخر',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFC85A5A),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
          ],

          // الحالة
          ReceiptStatusChip(
            status: receipt.status,
            size: StatusChipSize.small,
            variant: StatusChipVariant.soft,
          ),

          // الأولوية
          if (receipt.priority != ReceiptPriority.normal) ...[
            const SizedBox(width: 6),
            ReceiptPriorityChip(
              priority: receipt.priority,
              size: StatusChipSize.small,
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  PRICE STAT
// ═══════════════════════════════════════════════════════════

class _PriceStat extends StatelessWidget {
  const _PriceStat({
    required this.label,
    required this.value,
    required this.color,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}