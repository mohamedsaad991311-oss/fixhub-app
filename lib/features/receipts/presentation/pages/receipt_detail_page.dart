// lib/features/receipts/presentation/pages/receipt_detail_page.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../data/models/receipt.dart';
import '../providers/receipt_detail_provider.dart';
import '../providers/receipts_list_provider.dart';
import '../widgets/receipt_actions_bar.dart';
import '../widgets/receipt_status_chip.dart';
import '../widgets/workshop_control_section.dart';

class ReceiptDetailPage extends ConsumerWidget {
  const ReceiptDetailPage({super.key, required this.receiptId});

  final String receiptId;

  Future<void> _handleQuickStatusChange(
    BuildContext context,
    WidgetRef ref,
    Receipt receipt,
    ReceiptStatus newStatus,
  ) async {
    if (receipt.status == newStatus) return;

    final ok = await ref.read(receiptsListProvider.notifier).updateStatus(
          receiptId: receipt.id,
          newStatus: newStatus,
        );

    if (ok) {
      await ref.read(receiptDetailProvider(receiptId).notifier).refresh();
    }

    if (!context.mounted) return;
    final scheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'تم تحديث حالة الإيصال إلى "${newStatus.labelAr}"'
              : 'فشل تحديث حالة الإيصال',
        ),
        backgroundColor: ok ? null : scheme.error,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(receiptDetailProvider(receiptId));
    final receipt = state.receipt;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        elevation: 0,
        scrolledUnderElevation: 1,
        title: Text(
          receipt != null ? '#${receipt.receiptNumber}' : 'تفاصيل الإيصال',
          textDirection: TextDirection.ltr,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                ref.read(receiptDetailProvider(receiptId).notifier).refresh(),
          ),
        ],
      ),
      body: _buildBody(context, ref, state),
      bottomNavigationBar:
          state.hasReceipt ? ReceiptActionsBar(receipt: state.receipt!) : null,
    );
  }

  Widget _buildBody(
    BuildContext context,
    WidgetRef ref,
    ReceiptDetailState state,
  ) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.hasError && !state.hasReceipt) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.spaceLg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 56,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: AppSizes.spaceMd),
              Text(
                state.errorMessage ?? 'تعذر تحميل بيانات الإيصال',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSizes.spaceMd),
              FilledButton.icon(
                onPressed: () =>
                    ref.read(receiptDetailProvider(receiptId).notifier).load(),
                icon: const Icon(Icons.refresh),
                label: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      );
    }

    final receipt = state.receipt;
    if (receipt == null) {
      return const Center(child: Text('الإيصال غير موجود'));
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RefreshIndicator(
      onRefresh: () =>
          ref.read(receiptDetailProvider(receiptId).notifier).refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSizes.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // الحالة + المسطرة التفاعلية
            _StatusHeader(
              receipt: receipt,
              isDark: isDark,
              onStatusChanged: (newStatus) =>
                  _handleQuickStatusChange(context, ref, receipt, newStatus),
            ),

            const SizedBox(height: AppSizes.spaceSmMd),

            // التسعير (ظاهر فوق لسهولة القراءة)
            if (receipt.total > 0 ||
                receipt.deposit > 0 ||
                receipt.remainingAmount > 0 ||
                receipt.discount > 0 ||
                receipt.tax > 0) ...[
              _PricingSection(receipt: receipt),
              const SizedBox(height: AppSizes.spaceSmMd),
            ],

            // لوحة متابعة الورشة وتعيين الفني وصرف قطع الغيار
            WorkshopControlSection(receipt: receipt),

            const SizedBox(height: AppSizes.spaceSmMd),

            // العميل
            _Section(
              icon: Icons.person_outline,
              title: 'العميل',
              rows: [
                _Row(label: 'الاسم', value: receipt.customerName),
                if (receipt.customerPhone != null)
                  _Row(
                    label: 'التليفون',
                    value: receipt.customerPhone!,
                    ltr: true,
                  ),
                if (receipt.customerEmail != null)
                  _Row(
                    label: 'الإيميل',
                    value: receipt.customerEmail!,
                    ltr: true,
                  ),
                if (receipt.customerNotes != null)
                  _Row(label: 'ملاحظات', value: receipt.customerNotes!),
              ],
            ),

            const SizedBox(height: AppSizes.spaceSmMd),

            // الجهاز
            _Section(
              icon: Icons.smartphone_outlined,
              title: 'الجهاز',
              rows: [
                if (receipt.deviceType != null)
                  _Row(label: 'النوع', value: receipt.deviceType!),
                if (receipt.deviceBrand != null)
                  _Row(label: 'الماركة', value: receipt.deviceBrand!),
                if (receipt.deviceModel != null)
                  _Row(label: 'الموديل', value: receipt.deviceModel!),
                if (receipt.deviceImei != null)
                  _Row(label: 'IMEI', value: receipt.deviceImei!, ltr: true),
                if (receipt.deviceSerial != null)
                  _Row(
                    label: 'السيريال',
                    value: receipt.deviceSerial!,
                    ltr: true,
                  ),
                if (receipt.deviceColor != null)
                  _Row(label: 'اللون', value: receipt.deviceColor!),
                if (state.devicePassword != null &&
                    state.devicePassword!.isNotEmpty)
                  _Row(
                    label: 'كلمة السر',
                    value: state.devicePassword!,
                    ltr: true,
                  ),
                if (receipt.conditionNotes != null)
                  _Row(label: 'حالة الجهاز', value: receipt.conditionNotes!),
              ],
            ),

            const SizedBox(height: AppSizes.spaceSmMd),

            // الأعطال
            if (receipt.issues.isNotEmpty) ...[
              _IssuesSection(issues: receipt.issues),
              const SizedBox(height: AppSizes.spaceSmMd),
            ],

            // الملحقات
            if (receipt.accessories.isNotEmpty) ...[
              _AccessoriesSection(accessories: receipt.accessories),
              const SizedBox(height: AppSizes.spaceSmMd),
            ],

            // معلومات إضافية (أكورديون قابل للطي)
            _ExpandableCard(
              icon: Icons.schedule_outlined,
              title: 'معلومات إضافية',
              child: Column(
                children: [
                  if (receipt.createdAt != null)
                    _Row(
                      label: 'تاريخ الاستلام',
                      value: _fmtDateTime(receipt.createdAt!),
                    ),
                  if (receipt.expectedDeliveryDate != null)
                    _Row(
                      label: 'التسليم المتوقع',
                      value: _fmtDate(receipt.expectedDeliveryDate!),
                    ),
                  if (receipt.deliveredAt != null)
                    _Row(
                      label: 'تاريخ التسليم',
                      value: _fmtDateTime(receipt.deliveredAt!),
                    ),
                  if (receipt.warrantyDays > 0)
                    _Row(
                      label: 'الضمان',
                      value: '${receipt.warrantyDays} يوم',
                    ),
                  _Row(
                    label: 'الأولوية',
                    value: receipt.priority.labelAr,
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSizes.spaceSmMd),

            // سجل الحالة (Timeline) - أكورديون قابل للطي
            if (state.statusHistory.isNotEmpty)
              _ExpandableCard(
                icon: Icons.history_outlined,
                title: 'سجل الحالة (${state.statusHistory.length})',
                child: _HistoryList(history: state.statusHistory),
              ),

            const SizedBox(height: AppSizes.spaceLg),
          ],
        ),
      ),
    );
  }

  static String _fmtDate(DateTime d) {
    return '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
  }

  static String _fmtDateTime(DateTime d) {
    return '${_fmtDate(d)} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
}

class _StatusHeader extends StatelessWidget {
  const _StatusHeader({
    required this.receipt,
    required this.isDark,
    required this.onStatusChanged,
  });

  final Receipt receipt;
  final bool isDark;
  final ValueChanged<ReceiptStatus> onStatusChanged;

  @override
  Widget build(BuildContext context) {
    final isWaiting = receipt.status == ReceiptStatus.waitingParts;
    final headerColor = isWaiting
        ? const Color(0xFFD9822B)
        : receipt.status.color;

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceSmMd),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1E242B)
            : const Color(0xFFFBFDFD),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: headerColor.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: headerColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                ),
                child: Icon(receipt.status.icon, color: headerColor, size: 24),
              ),
              const SizedBox(width: AppSizes.spaceSmMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      receipt.status.labelAr,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: headerColor,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (receipt.isDelayed)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE07A7A)
                                  .withValues(alpha: 0.18),
                              borderRadius:
                                  BorderRadius.circular(AppSizes.radiusSm),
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
                        ReceiptPriorityChip(
                          priority: receipt.priority,
                          size: StatusChipSize.small,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // المسطرة التفاعلية (تغيير الحالة بتكة واحدة)
          _DetailStatusRuler(
            currentStatus: receipt.status,
            isDark: isDark,
            onStatusChanged: onStatusChanged,
          ),
        ],
      ),
    );
  }
}

class _DetailStatusRuler extends StatelessWidget {
  const _DetailStatusRuler({
    required this.currentStatus,
    required this.isDark,
    required this.onStatusChanged,
  });

  final ReceiptStatus currentStatus;
  final bool isDark;
  final ValueChanged<ReceiptStatus> onStatusChanged;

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

    final trackInactive = isDark
        ? const Color(0xFF333D48)
        : const Color(0xFFE2E8F0);
    final activeColor = isWaiting
        ? const Color(0xFFD9822B)
        : (activeIndex >= 0
            ? steps[activeIndex].activeColor
            : const Color(0xFF4A8FB5));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF161B21).withValues(alpha: 0.7)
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
                margin: const EdgeInsets.only(bottom: 16),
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
            onTap: () => onStatusChanged(step.status),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: isCurrent ? 30 : 24,
                    height: isCurrent ? 30 : 24,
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
                      size: isCurrent ? 16 : 13,
                      color: isCurrent || isDone
                          ? Colors.white
                          : (isDark
                              ? const Color(0xFF64748B)
                              : const Color(0xFF94A3B8)),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    displayLabel,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 10,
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

class _ExpandableCard extends StatelessWidget {
  const _ExpandableCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1E242B)
            : const Color(0xFFFBFDFD),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: isDark
              ? const Color(0xFF2E3742)
              : const Color(0xFFE2E8F0),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: false,
          leading: Icon(
            icon,
            size: 18,
            color: isDark
                ? const Color(0xFF7BB7D4)
                : const Color(0xFF3A7CA5),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(
            AppSizes.spaceSmMd,
            0,
            AppSizes.spaceSmMd,
            AppSizes.spaceSmMd,
          ),
          children: [child],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.rows,
  });

  final IconData icon;
  final String title;
  final List<_Row> rows;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceSmMd),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1E242B)
            : const Color(0xFFFBFDFD),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: isDark
              ? const Color(0xFF2E3742)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: isDark
                    ? const Color(0xFF7BB7D4)
                    : const Color(0xFF3A7CA5),
              ),
              const SizedBox(width: AppSizes.spaceSm),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.spaceSmMd),
          ...rows,
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.ltr = false});

  final String label;
  final String value;
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSizes.spaceSm),
          Expanded(
            child: Text(
              value,
              textDirection: ltr ? TextDirection.ltr : null,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IssuesSection extends StatelessWidget {
  const _IssuesSection({required this.issues});

  final List<ReceiptIssue> issues;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark
        ? const Color(0xFF7BB7D4)
        : const Color(0xFF3A7CA5);

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceSmMd),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1E242B)
            : const Color(0xFFFBFDFD),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: isDark
              ? const Color(0xFF2E3742)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.build_outlined, size: 18, color: accent),
              const SizedBox(width: AppSizes.spaceSm),
              Text(
                'الأعطال (${issues.length})',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.spaceSm),
          ...List.generate(issues.length, (i) {
            final issue = issues[i];
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSizes.spaceSm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          issue.title,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface,
                          ),
                        ),
                        if (issue.description != null &&
                            issue.description!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            issue.description!,
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _AccessoriesSection extends StatelessWidget {
  const _AccessoriesSection({required this.accessories});

  final List<ReceiptAccessory> accessories;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark
        ? const Color(0xFF7BB7D4)
        : const Color(0xFF3A7CA5);
    final included = accessories.where((a) => a.isIncluded).toList();

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceSmMd),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1E242B)
            : const Color(0xFFFBFDFD),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: isDark
              ? const Color(0xFF2E3742)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.inventory_2_outlined,
                size: 18,
                color: accent,
              ),
              const SizedBox(width: AppSizes.spaceSm),
              Text(
                'الملحقات (${included.length})',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.spaceSm),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: included
                .map(
                  (a) => Chip(
                    avatar: Icon(
                      Icons.check_circle,
                      size: 14,
                      color: accent,
                    ),
                    label: Text(a.name),
                    labelStyle: const TextStyle(fontSize: 12),
                    padding: EdgeInsets.zero,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _PricingSection extends StatelessWidget {
  const _PricingSection({required this.receipt});

  final Receipt receipt;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark
        ? const Color(0xFF7BB7D4)
        : const Color(0xFF3A7CA5);

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceSmMd),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1F2A33)
            : const Color(0xFFF1F6FA),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: accent.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.attach_money_outlined,
                size: 18,
                color: accent,
              ),
              const SizedBox(width: AppSizes.spaceSm),
              Text(
                'التسعير',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.spaceSmMd),
          if (receipt.discount > 0)
            _PriceRow(
              label: 'الخصم',
              value: '-${CurrencyFormatter.format(receipt.discount)}',
              scheme: scheme,
              color: const Color(0xFFC85A5A),
            ),
          if (receipt.tax > 0)
            _PriceRow(
              label: 'الضريبة',
              value: CurrencyFormatter.format(receipt.tax),
              scheme: scheme,
            ),
          Divider(height: 12, color: scheme.outlineVariant.withValues(alpha: 0.5)),
          _PriceRow(
            label: 'الإجمالي',
            value: CurrencyFormatter.format(receipt.total),
            scheme: scheme,
            bold: true,
          ),
          if (receipt.deposit > 0)
            _PriceRow(
              label: 'المدفوع',
              value: CurrencyFormatter.format(receipt.deposit),
              scheme: scheme,
              color: isDark
                  ? const Color(0xFF52B788)
                  : const Color(0xFF2D8A68),
            ),
          if (receipt.remainingAmount > 0)
            _PriceRow(
              label: 'المتبقي',
              value: CurrencyFormatter.format(receipt.remainingAmount),
              scheme: scheme,
              color: isDark
                  ? const Color(0xFFE07A7A)
                  : const Color(0xFFC85A5A),
              bold: true,
            ),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.label,
    required this.value,
    required this.scheme,
    this.color,
    this.bold = false,
  });

  final String label;
  final String value;
  final ColorScheme scheme;
  final Color? color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              color: scheme.onSurface,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: bold ? 15 : 13,
              fontWeight: FontWeight.w700,
              color: color ?? scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryList extends StatelessWidget {
  const _HistoryList({required this.history});

  final List history;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: history.map((h) {
        final fromStatus = h['from_status'] as String?;
        final toStatus = h['to_status'] as String?;
        final notes = h['notes'] as String?;
        final changedAt = h['changed_at'] as String?;

        final to = ReceiptStatusX.fromString(toStatus);
        final from =
            fromStatus != null ? ReceiptStatusX.fromString(fromStatus) : null;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: to.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                ),
                child: Icon(to.icon, size: 15, color: to.color),
              ),
              const SizedBox(width: AppSizes.spaceSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      spacing: 4,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (from != null) ...[
                          Text(
                            from.labelAr,
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward,
                            size: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ],
                        Text(
                          to.labelAr,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: to.color,
                          ),
                        ),
                      ],
                    ),
                    if (notes != null && notes.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        notes,
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurface,
                        ),
                      ),
                    ],
                    if (changedAt != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        _fmt(changedAt),
                        style: TextStyle(
                          fontSize: 10,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  String _fmt(String iso) {
    final d = DateTime.tryParse(iso);
    if (d == null) return iso;
    return '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
}