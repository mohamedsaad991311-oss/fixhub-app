// lib/features/receipts/presentation/pages/receipt_detail_page.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/tr.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../data/models/receipt.dart';
import '../providers/receipt_detail_provider.dart';
import '../widgets/receipt_actions_bar.dart';
import '../widgets/receipt_status_chip.dart';
import '../widgets/workshop_control_section.dart';

class ReceiptDetailPage extends ConsumerWidget {
  const ReceiptDetailPage({super.key, required this.receiptId});

  final String receiptId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(receiptDetailProvider(receiptId));
    final receipt = state.receipt;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          receipt != null
              ? '#${receipt.receiptNumber}'
              : tr(context, 'تفاصيل الإيصال', 'Receipt Details'),
          textDirection: TextDirection.ltr,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: tr(context, 'تحديث', 'Refresh'),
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
                state.errorMessage ??
                    tr(context, 'تعذر تحميل بيانات الإيصال',
                        'Failed to load receipt details'),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSizes.spaceMd),
              FilledButton.icon(
                onPressed: () =>
                    ref.read(receiptDetailProvider(receiptId).notifier).load(),
                icon: const Icon(Icons.refresh),
                label: Text(tr(context, 'إعادة المحاولة', 'Try Again')),
              ),
            ],
          ),
        ),
      );
    }

    final receipt = state.receipt;
    if (receipt == null) {
      return Center(
          child: Text(tr(context, 'الإيصال غير موجود', 'Receipt not found')));
    }

    return RefreshIndicator(
      onRefresh: () =>
          ref.read(receiptDetailProvider(receiptId).notifier).refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSizes.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // الحالة
            _StatusHeader(receipt: receipt),

            const SizedBox(height: AppSizes.spaceSmMd),

            // لوحة متابعة الورشة وتعيين الفني وصرف قطع الغيار
            WorkshopControlSection(receipt: receipt),

            const SizedBox(height: AppSizes.spaceMd),

            // العميل
            _Section(
              icon: Icons.person_outline,
              title: tr(context, 'العميل', 'Customer'),
              rows: [
                _Row(
                  label: tr(context, 'الاسم', 'Name'),
                  value: receipt.customerName,
                ),
                if (receipt.customerPhone != null)
                  _Row(
                    label: tr(context, 'التليفون', 'Phone'),
                    value: receipt.customerPhone!,
                    ltr: true,
                  ),
                if (receipt.customerEmail != null)
                  _Row(
                    label: tr(context, 'الإيميل', 'Email'),
                    value: receipt.customerEmail!,
                    ltr: true,
                  ),
                if (receipt.customerNotes != null)
                  _Row(
                    label: tr(context, 'ملاحظات', 'Notes'),
                    value: receipt.customerNotes!,
                  ),
              ],
            ),

            const SizedBox(height: AppSizes.spaceSmMd),

            // الجهاز
            _Section(
              icon: Icons.smartphone_outlined,
              title: tr(context, 'الجهاز', 'Device'),
              rows: [
                if (receipt.deviceType != null)
                  _Row(
                    label: tr(context, 'النوع', 'Type'),
                    value: receipt.deviceType!,
                  ),
                if (receipt.deviceBrand != null)
                  _Row(
                    label: tr(context, 'الماركة', 'Brand'),
                    value: receipt.deviceBrand!,
                  ),
                if (receipt.deviceModel != null)
                  _Row(
                    label: tr(context, 'الموديل', 'Model'),
                    value: receipt.deviceModel!,
                  ),
                if (receipt.deviceImei != null)
                  _Row(
                    label: 'IMEI',
                    value: receipt.deviceImei!,
                    ltr: true,
                  ),
                if (receipt.deviceSerial != null)
                  _Row(
                    label: tr(context, 'السيريال', 'Serial'),
                    value: receipt.deviceSerial!,
                    ltr: true,
                  ),
                if (receipt.deviceColor != null)
                  _Row(
                    label: tr(context, 'اللون', 'Color'),
                    value: receipt.deviceColor!,
                  ),
                if (state.devicePassword != null &&
                    state.devicePassword!.isNotEmpty)
                  _Row(
                    label: tr(context, 'كلمة السر', 'Password'),
                    value: state.devicePassword!,
                    ltr: true,
                  ),
                if (receipt.conditionNotes != null)
                  _Row(
                    label: tr(context, 'حالة الجهاز', 'Condition'),
                    value: receipt.conditionNotes!,
                  ),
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

            // التسعير
            if (receipt.total > 0 ||
                receipt.deposit > 0 ||
                receipt.remainingAmount > 0 ||
                receipt.discount > 0 ||
                receipt.tax > 0)
              _PricingSection(receipt: receipt),

            const SizedBox(height: AppSizes.spaceSmMd),

            // معلومات إضافية
            _Section(
              icon: Icons.schedule_outlined,
              title: tr(context, 'معلومات إضافية', 'Additional Info'),
              rows: [
                if (receipt.createdAt != null)
                  _Row(
                    label: tr(context, 'تاريخ الاستلام', 'Received Date'),
                    value: _fmtDateTime(receipt.createdAt!),
                  ),
                if (receipt.expectedDeliveryDate != null)
                  _Row(
                    label: tr(context, 'التسليم المتوقع', 'Expected Delivery'),
                    value: _fmtDate(receipt.expectedDeliveryDate!),
                  ),
                if (receipt.deliveredAt != null)
                  _Row(
                    label: tr(context, 'تاريخ التسليم', 'Delivered Date'),
                    value: _fmtDateTime(receipt.deliveredAt!),
                  ),
                if (receipt.warrantyDays > 0)
                  _Row(
                    label: tr(context, 'الضمان', 'Warranty'),
                    value: tr(
                      context,
                      '${receipt.warrantyDays} يوم',
                      '${receipt.warrantyDays} days',
                    ),
                  ),
                _Row(
                  label: tr(context, 'الأولوية', 'Priority'),
                  value: receipt.priority.labelAr,
                ),
              ],
            ),

            const SizedBox(height: AppSizes.spaceSmMd),

            // سجل الحالة (Timeline)
            if (state.statusHistory.isNotEmpty)
              _HistorySection(history: state.statusHistory),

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
  const _StatusHeader({required this.receipt});

  final Receipt receipt;

  @override
  Widget build(BuildContext context) {
    final color = receipt.status.color;

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceSmMd),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            ),
            child: Icon(receipt.status.icon, color: color, size: 26),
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
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (receipt.isDelayed) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444).withValues(alpha: 0.2),
                          borderRadius:
                              BorderRadius.circular(AppSizes.radiusSm),
                        ),
                        child: Text(
                          tr(context, 'متأخر', 'Delayed'),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFEF4444),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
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
        color:
            isDark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: scheme.primary),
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

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceSmMd),
      decoration: BoxDecoration(
        color:
            isDark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.build_outlined, size: 18, color: scheme.primary),
              const SizedBox(width: AppSizes.spaceSm),
              Text(
                tr(
                  context,
                  'الأعطال (${issues.length})',
                  'Issues (${issues.length})',
                ),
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
                      color: scheme.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: scheme.primary,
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
    final included = accessories.where((a) => a.isIncluded).toList();

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceSmMd),
      decoration: BoxDecoration(
        color:
            isDark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.5),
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
                color: scheme.primary,
              ),
              const SizedBox(width: AppSizes.spaceSm),
              Text(
                tr(
                  context,
                  'الملحقات (${included.length})',
                  'Accessories (${included.length})',
                ),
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
                      color: scheme.primary,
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

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceSmMd),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: scheme.primary.withValues(alpha: 0.3),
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
                color: scheme.primary,
              ),
              const SizedBox(width: AppSizes.spaceSm),
              Text(
                tr(context, 'التسعير', 'Pricing'),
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
              label: tr(context, 'الخصم', 'Discount'),
              value: '-${CurrencyFormatter.format(receipt.discount)}',
              scheme: scheme,
              color: const Color(0xFFEF4444),
            ),
          if (receipt.tax > 0)
            _PriceRow(
              label: tr(context, 'الضريبة', 'Tax'),
              value: CurrencyFormatter.format(receipt.tax),
              scheme: scheme,
            ),
          Divider(height: 12, color: scheme.outlineVariant),
          _PriceRow(
            label: tr(context, 'الإجمالي', 'Total'),
            value: CurrencyFormatter.format(receipt.total),
            scheme: scheme,
            bold: true,
          ),
          if (receipt.deposit > 0)
            _PriceRow(
              label: tr(context, 'المدفوع', 'Paid'),
              value: CurrencyFormatter.format(receipt.deposit),
              scheme: scheme,
              color: const Color(0xFF10B981),
            ),
          if (receipt.remainingAmount > 0)
            _PriceRow(
              label: tr(context, 'المتبقي', 'Remaining'),
              value: CurrencyFormatter.format(receipt.remainingAmount),
              scheme: scheme,
              color: scheme.error,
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

class _HistorySection extends StatelessWidget {
  const _HistorySection({required this.history});

  final List history;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceSmMd),
      decoration: BoxDecoration(
        color:
            isDark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.history_outlined,
                size: 18,
                color: scheme.primary,
              ),
              const SizedBox(width: AppSizes.spaceSm),
              Text(
                tr(context, 'سجل الحالة', 'Status History'),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.spaceSmMd),
          ...history.map((h) {
            final fromStatus = h['from_status'] as String?;
            final toStatus = h['to_status'] as String?;
            final notes = h['notes'] as String?;
            final changedAt = h['changed_at'] as String?;

            final to = ReceiptStatusX.fromString(toStatus);
            final from = fromStatus != null
                ? ReceiptStatusX.fromString(fromStatus)
                : null;

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: to.color.withValues(alpha: 0.15),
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
                        Row(
                          children: [
                            if (from != null) ...[
                              Text(
                                from.labelAr,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: Icon(
                                  Icons.arrow_forward,
                                  size: 12,
                                  color: scheme.onSurfaceVariant,
                                ),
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
          }),
        ],
      ),
    );
  }

  String _fmt(String iso) {
    final d = DateTime.tryParse(iso);
    if (d == null) return iso;
    return '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
}
