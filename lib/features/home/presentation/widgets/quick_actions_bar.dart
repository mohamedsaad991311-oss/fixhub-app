// lib/features/home/presentation/widgets/quick_actions_bar.dart

import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n_ext.dart';

class QuickActionsBar extends StatelessWidget {
  const QuickActionsBar({
    super.key,
    this.onPos,
    this.onNewReceipt,
    this.onAddInventory,
    this.onAddExpense,
    this.onSupplierInvoice,
  });

  final VoidCallback? onPos;
  final VoidCallback? onNewReceipt;
  final VoidCallback? onAddInventory;
  final VoidCallback? onAddExpense;
  final VoidCallback? onSupplierInvoice;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 600;

        final actions = <_ActionData>[
          _ActionData(
            label: l10n.quickActionPos,
            icon: Icons.point_of_sale,
            color: const Color(0xFF10B981),
            onTap: onPos,
            isPrimary: true,
          ),
          _ActionData(
            label: l10n.newReceipt,
            icon: Icons.add_circle_outline,
            color: Theme.of(context).colorScheme.primary,
            onTap: onNewReceipt,
          ),
          _ActionData(
            label: l10n.quickActionAddItem,
            icon: Icons.inventory_2_outlined,
            color: const Color(0xFF3B82F6),
            onTap: onAddInventory,
          ),
          _ActionData(
            label: l10n.quickActionAddExpense,
            icon: Icons.trending_down_outlined,
            color: const Color(0xFFEF4444),
            onTap: onAddExpense,
          ),
          _ActionData(
            label: l10n.quickActionSupplierInvoice,
            icon: Icons.receipt_outlined,
            color: const Color(0xFF8B5CF6),
            onTap: onSupplierInvoice,
          ),
        ];

        if (isNarrow) {
          return Column(
            children: [
              Row(
                children: [
                  Expanded(child: _ActionTile(data: actions[0])),
                  const SizedBox(width: AppSizes.spaceSmMd),
                  Expanded(child: _ActionTile(data: actions[1])),
                  const SizedBox(width: AppSizes.spaceSmMd),
                  Expanded(child: _ActionTile(data: actions[2])),
                ],
              ),
              const SizedBox(height: AppSizes.spaceSmMd),
              Row(
                children: [
                  Expanded(child: _ActionTile(data: actions[3])),
                  const SizedBox(width: AppSizes.spaceSmMd),
                  Expanded(child: _ActionTile(data: actions[4])),
                ],
              ),
            ],
          );
        }

        return Row(
          children: [
            for (int i = 0; i < actions.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSizes.spaceSmMd),
              Expanded(child: _ActionTile(data: actions[i])),
            ],
          ],
        );
      },
    );
  }
}

class _ActionData {
  const _ActionData({
    required this.label,
    required this.icon,
    required this.color,
    this.onTap,
    this.isPrimary = false,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  final bool isPrimary;
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.data});

  final _ActionData data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDisabled = data.onTap == null;

    final bgColor = data.isPrimary
        ? data.color
        : (isDark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLow);

    final fgColor = data.isPrimary ? scheme.onPrimary : data.color;
    final labelColor = data.isPrimary ? scheme.onPrimary : scheme.onSurface;

    return Opacity(
      opacity: isDisabled ? 0.5 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: data.onTap,
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.spaceSmMd,
              vertical: AppSizes.spaceSmMd,
            ),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(AppSizes.radiusLg),
              border: data.isPrimary
                  ? null
                  : Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.5),
                    ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: data.isPrimary
                        ? Colors.white.withValues(alpha: 0.2)
                        : fgColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                  ),
                  child: Icon(
                    data.icon,
                    size: 20,
                    color: data.isPrimary ? scheme.onPrimary : fgColor,
                  ),
                ),
                const SizedBox(width: AppSizes.spaceSm),
                Expanded(
                  child: Text(
                    data.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: labelColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
