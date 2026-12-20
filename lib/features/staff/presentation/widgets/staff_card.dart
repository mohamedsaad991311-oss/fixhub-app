// lib/features/staff/presentation/widgets/staff_card.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/services/staff_service.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../auth/data/models/app_user.dart' show UserRole;
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/staff_member.dart';
import '../providers/staff_list_provider.dart';
import 'role_badge.dart';

class StaffCard extends ConsumerWidget {
  const StaffCard({
    super.key,
    required this.member,
    this.onTap,
    this.onLongPress,
  });

  final StaffMember member;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentUser = ref.watch(authProvider).valueOrNull?.user;
    final isOwner = currentUser?.role == UserRole.owner;
    final rate = member.effectiveRate;

    return Material(
      color: isDark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radiusLg),
            border: Border.all(
              color: !member.isActive
                  ? const Color(0xFFEF4444).withValues(alpha: 0.3)
                  : scheme.outlineVariant.withValues(alpha: 0.5),
              width: !member.isActive ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ─── Header: avatar + name + role + quick permissions button ───
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.spaceSmMd,
                  AppSizes.spaceSm,
                  AppSizes.spaceSmMd,
                  AppSizes.spaceSm,
                ),
                child: Row(
                  children: [
                    _Avatar(member: member, scheme: scheme),
                    const SizedBox(width: AppSizes.spaceSm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  member.displayName(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ),
                              if (!member.isActive)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEF4444)
                                        .withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(
                                      AppSizes.radiusSm,
                                    ),
                                  ),
                                  child: const Text(
                                    'معطّل',
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFEF4444),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              RoleBadge(
                                role: member.role,
                                size: RoleBadgeSize.small,
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.secondaryContainer
                                      .withValues(alpha: 0.6),
                                  borderRadius: BorderRadius.circular(
                                    AppSizes.radiusSm,
                                  ),
                                ),
                                child: Text(
                                  member.salaryType.shortLabelAr,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onSecondaryContainer,
                                  ),
                                ),
                              ),
                              if (member.hasAccount)
                                const Icon(
                                  Icons.verified_user,
                                  size: 13,
                                  color: Color(0xFF10B981),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // زر الصلاحيات السريع (للأونر فقط وله غير الأونر)
                    if (isOwner && !member.isOwner)
                      IconButton(
                        tooltip: 'تعديل صلاحيات الموظف (للأونر فقط)',
                        icon: Icon(
                          Icons.admin_panel_settings_outlined,
                          color: scheme.primary,
                          size: 20,
                        ),
                        onPressed: () =>
                            _openQuickPermissionsDialog(context, ref),
                      ),
                  ],
                ),
              ),

              Divider(
                height: 1,
                color: scheme.outlineVariant.withValues(alpha: 0.4),
              ),

              // ─── Body: contact info ───
              Padding(
                padding: const EdgeInsets.all(AppSizes.spaceSmMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (member.phone != null && member.phone!.isNotEmpty)
                      _ContactRow(
                        icon: Icons.phone_outlined,
                        value: member.phone!,
                        ltr: true,
                        scheme: scheme,
                      ),
                    if (member.email != null && member.email!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      _ContactRow(
                        icon: Icons.email_outlined,
                        value: member.email!,
                        ltr: true,
                        scheme: scheme,
                      ),
                    ],
                  ],
                ),
              ),

              // ─── Footer: salary type + rate ───
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.spaceSmMd,
                  vertical: AppSizes.spaceSm,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.3),
                  border: Border(
                    top: BorderSide(
                      color: scheme.outlineVariant.withValues(alpha: 0.4),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.payments_outlined,
                      size: 13,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      member.salaryType.labelAr,
                      style: TextStyle(
                        fontSize: 10,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    if (rate > 0)
                      Text(
                        CurrencyFormatter.format(rate),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF10B981),
                        ),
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

  Future<void> _openQuickPermissionsDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    var perms = member.permissions;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) {
          Widget tile(
            String title,
            bool val,
            StaffPermissions Function(bool) updater,
          ) {
            return SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(title, style: const TextStyle(fontSize: 13)),
              value: val,
              onChanged: (v) => setSt(() => perms = updater(v)),
            );
          }

          return AlertDialog(
            title: Text('صلاحيات: ${member.displayName()}'),
            content: SizedBox(
              width: 380,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    tile('الصيانة والاستلام والتسليم', perms.canManageReceipts,
                        (v) => perms.copyWith(canManageReceipts: v)),
                    tile('المبيعات والكاشير (POS)', perms.canManageSales,
                        (v) => perms.copyWith(canManageSales: v)),
                    tile('المخزن وقطع الغيار', perms.canManageInventory,
                        (v) => perms.copyWith(canManageInventory: v)),
                    tile('اليومية والخزن والتحصيل', perms.canManageLedger,
                        (v) => perms.copyWith(canManageLedger: v)),
                    tile('المصروفات', perms.canManageExpenses,
                        (v) => perms.copyWith(canManageExpenses: v)),
                    tile('منح خصومات للعملاء', perms.canGiveDiscounts,
                        (v) => perms.copyWith(canGiveDiscounts: v)),
                    tile('الموردين والمشتريات', perms.canManageSuppliers,
                        (v) => perms.copyWith(canManageSuppliers: v)),
                    tile('التقارير والأرباح', perms.canViewReports,
                        (v) => perms.copyWith(canViewReports: v)),
                    tile('إدارة الموظفين والرواتب', perms.canManageStaff,
                        (v) => perms.copyWith(canManageStaff: v)),
                    tile('تعديل الإعدادات', perms.canManageSettings,
                        (v) => perms.copyWith(canManageSettings: v)),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('حفظ الصلاحيات'),
              ),
            ],
          );
        },
      ),
    );

    if (saved != true || !context.mounted) return;

    final ok = await ref
        .read(staffServiceProvider)
        .updatePermissions(member.id, perms);

    if (!context.mounted) return;
    if (ok) {
      ref.read(staffListProvider.notifier).refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم تحديث صلاحيات ${member.displayName()} ✅'),
          backgroundColor: const Color(0xFF10B981),
        ),
      );
    }
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.member, required this.scheme});

  final StaffMember member;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    if (member.avatarUrl != null && member.avatarUrl!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        child: Image.network(
          member.avatarUrl!,
          width: 44,
          height: 44,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _initialsAvatar(),
        ),
      );
    }
    return _initialsAvatar();
  }

  Widget _initialsAvatar() {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      ),
      alignment: Alignment.center,
      child: Text(
        member.initials,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: scheme.primary,
        ),
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.icon,
    required this.value,
    required this.scheme,
    this.ltr = false,
  });

  final IconData icon;
  final String value;
  final ColorScheme scheme;
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: scheme.onSurfaceVariant),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textDirection: ltr ? TextDirection.ltr : null,
            style: TextStyle(
              fontSize: 12,
              color: scheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
