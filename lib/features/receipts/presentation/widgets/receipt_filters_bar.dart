// lib/features/receipts/presentation/widgets/receipt_filters_bar.dart

import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/services/receipt_service.dart';
import '../../data/models/receipt.dart';

/// ═══════════════════════════════════════════════════════════
/// ReceiptFiltersBar — شريط فلاتر سريع ومختصر بأعداد حية
/// ═══════════════════════════════════════════════════════════
class ReceiptFiltersBar extends StatelessWidget {
  const ReceiptFiltersBar({
    super.key,
    required this.filter,
    required this.searchController,
    required this.onSearchChanged,
    required this.onStatusChanged,
    required this.onToggleActive,
    required this.onToggleDelayed,
    required this.onClearFilters,
    required this.statusCounts,
  });

  final ReceiptFilter filter;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<ReceiptStatus?> onStatusChanged;
  final VoidCallback onToggleActive;
  final VoidCallback onToggleDelayed;
  final VoidCallback onClearFilters;
  final Map<ReceiptStatus, int> statusCounts;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final totalCount = statusCounts.values.fold(0, (a, b) => a + b);

    final hasAnyFilter = filter.status != null ||
        filter.onlyActive ||
        filter.onlyDelayed ||
        (filter.customerSearch?.isNotEmpty ?? false);

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.spaceMd,
        AppSizes.spaceSm,
        AppSizes.spaceMd,
        AppSizes.spaceSm,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161B21) : const Color(0xFFF4F7FA),
        border: Border(
          bottom: BorderSide(
            color: isDark ? const Color(0xFF2A333D) : const Color(0xFFE2E8F0),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ─── شريط البحث ───
          TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'بحث باسم العميل، رقم الإيصال، أو التليفون',
              prefixIcon: Icon(
                Icons.search,
                size: 19,
                color: scheme.onSurfaceVariant,
              ),
              suffixIcon: searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 17),
                      onPressed: () {
                        searchController.clear();
                        onSearchChanged('');
                      },
                    )
                  : null,
              filled: true,
              fillColor:
                  isDark ? const Color(0xFF1E242B) : Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSizes.spaceSmMd,
                vertical: 8,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                borderSide: BorderSide(
                  color: isDark
                      ? const Color(0xFF2E3742)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                borderSide: const BorderSide(
                  color: Color(0xFF3A7CA5),
                  width: 1.4,
                ),
              ),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),

          // ─── Chips أفقية سريعة بأعداد حية ───
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _QuickChip(
                  label: 'الكل',
                  count: totalCount,
                  isSelected: filter.status == null && !filter.onlyDelayed,
                  color: const Color(0xFF3A7CA5),
                  onTap: () {
                    onStatusChanged(null);
                    if (filter.onlyDelayed) onToggleDelayed();
                  },
                ),
                const SizedBox(width: 6),
                _QuickChip(
                  label: 'جاري',
                  count: (statusCounts[ReceiptStatus.inProgress] ?? 0) +
                      (statusCounts[ReceiptStatus.received] ?? 0),
                  isSelected: filter.status == ReceiptStatus.inProgress,
                  color: const Color(0xFF3A7CA5),
                  onTap: () => onStatusChanged(ReceiptStatus.inProgress),
                ),
                const SizedBox(width: 6),
                _QuickChip(
                  label: 'بانتظار قطعة',
                  count: statusCounts[ReceiptStatus.waitingParts] ?? 0,
                  isSelected: filter.status == ReceiptStatus.waitingParts,
                  color: const Color(0xFFD9822B),
                  onTap: () => onStatusChanged(ReceiptStatus.waitingParts),
                ),
                const SizedBox(width: 6),
                _QuickChip(
                  label: 'جاهز',
                  count: statusCounts[ReceiptStatus.ready] ?? 0,
                  isSelected: filter.status == ReceiptStatus.ready,
                  color: const Color(0xFF2D8A68),
                  onTap: () => onStatusChanged(ReceiptStatus.ready),
                ),
                const SizedBox(width: 6),
                _QuickChip(
                  label: 'مسلّم',
                  count: statusCounts[ReceiptStatus.delivered] ?? 0,
                  isSelected: filter.status == ReceiptStatus.delivered,
                  color: const Color(0xFF64748B),
                  onTap: () => onStatusChanged(ReceiptStatus.delivered),
                ),
                const SizedBox(width: 6),
                _QuickChip(
                  label: 'متأخر',
                  count: 0,
                  isSelected: filter.onlyDelayed,
                  color: const Color(0xFFC85A5A),
                  showCountIfZero: false,
                  onTap: onToggleDelayed,
                ),
                if (hasAnyFilter) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'مسح الفلاتر',
                    onPressed: onClearFilters,
                    icon: const Icon(Icons.close, size: 18),
                    visualDensity: VisualDensity.compact,
                    constraints:
                        const BoxConstraints(minWidth: 30, minHeight: 30),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.color,
    required this.onTap,
    this.showCountIfZero = true,
  });

  final String label;
  final int count;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;
  final bool showCountIfZero;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: isDark ? 0.25 : 0.14)
              : (isDark ? const Color(0xFF1E242B) : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? color
                : (isDark
                    ? const Color(0xFF2E3742)
                    : const Color(0xFFDDE5EE)),
            width: isSelected ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected
                    ? color
                    : (isDark
                        ? const Color(0xFFCBD5E1)
                        : const Color(0xFF475569)),
              ),
            ),
            if (showCountIfZero || count > 0) ...[
              const SizedBox(width: 5),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 5.5, vertical: 1),
                decoration: BoxDecoration(
                  color: isSelected
                      ? color
                      : (isDark
                          ? const Color(0xFF334155)
                          : const Color(0xFFE2E8F0)),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: isSelected
                        ? Colors.white
                        : (isDark
                            ? const Color(0xFFCBD5E1)
                            : const Color(0xFF475569)),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}