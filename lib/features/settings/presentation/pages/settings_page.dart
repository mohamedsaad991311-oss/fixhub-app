import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/services/settings_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/app_settings.dart';
import '../widgets/settings_section.dart';
import '../widgets/settings_tile.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(appSettingsNotifierProvider);
    final scheme = Theme.of(context).colorScheme;
    final authState = ref.watch(authProvider).valueOrNull;
    final user = authState?.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الإعدادات'),
        centerTitle: false,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 900;
          final padding = isWide ? AppSizes.spaceLg : AppSizes.spaceMd;

          return SingleChildScrollView(
            padding: EdgeInsets.all(padding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSizes.maxContentWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  settingsAsync.when(
                    data: (settings) => _buildHeader(context, settings, scheme),
                    loading: () => _buildHeaderSkeleton(scheme),
                    error: (_, __) => _buildHeaderSkeleton(scheme),
                  ),

                  const SizedBox(height: AppSizes.spaceLg),

                  // ═══ قسم أوضاع النشاط والربط المالي ═══
                  settingsAsync.when(
                    data: (settings) =>
                        _buildBusinessModeCard(context, ref, settings, scheme),
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),

                  const SizedBox(height: AppSizes.spaceMdLg),

                  // ═══ قسم الورشة / المحل ═══
                  SettingsSection(
                    title: 'الورشة والمحل',
                    icon: Icons.store_outlined,
                    children: [
                      SettingsTile(
                        icon: Icons.mail_outline,
                        title: 'دعوات الموظفين',
                        subtitle: 'إدارة دعوات الانضمام لفريق العمل',
                        onTap: () => context.push('/invitations'),
                      ),
                      SettingsTile(
                        icon: Icons.store,
                        title: 'معلومات الورشة / المحل',
                        subtitle: 'الاسم، العنوان، الشعار',
                        onTap: () => context.push(RouteNames.shopInfo),
                      ),
                      SettingsTile(
                        icon: Icons.chat,
                        title: 'إعدادات الواتساب',
                        subtitle: 'الرقم وقوالب الرسائل',
                        onTap: () => context.push(RouteNames.whatsappSettings),
                      ),
                      SettingsTile(
                        icon: Icons.build_circle_outlined,
                        title: 'قائمة الأعطال السريعة',
                        subtitle: 'إضافة وتعديل وحذف الأعطال المحفوظة',
                        onTap: () => context.push(RouteNames.issueTemplates),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSizes.spaceMdLg),

                  // ═══ قسم المظهر ═══
                  SettingsSection(
                    title: 'المظهر',
                    icon: Icons.palette_outlined,
                    children: [
                      SettingsTile(
                        icon: Icons.color_lens_outlined,
                        title: 'الثيم والمظهر',
                        subtitle: '5 ثيمات، وضع فاتح/داكن',
                        onTap: () => context.push(RouteNames.themeSettings),
                      ),
                      SettingsTile(
                        icon: Icons.language,
                        title: 'اللغة',
                        subtitle: 'العربية / English',
                        onTap: () => context.push(RouteNames.languageSettings),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSizes.spaceMdLg),

                  // ═══ قسم الأمان ═══
                  SettingsSection(
                    title: 'الأمان',
                    icon: Icons.shield_outlined,
                    children: [
                      SettingsTile(
                        icon: Icons.lock_outline,
                        title: 'الأمان والخصوصية',
                        subtitle: 'قفل PIN، البصمة',
                        onTap: () => context.push(RouteNames.securitySettings),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSizes.spaceMdLg),

                  // ═══ قسم البيانات ═══
                  SettingsSection(
                    title: 'البيانات',
                    icon: Icons.cloud_outlined,
                    children: [
                      SettingsTile(
                        icon: Icons.backup_outlined,
                        title: 'النسخ الاحتياطي',
                        subtitle: 'نسخ سحابية ومحلية',
                        onTap: () => context.push(RouteNames.backupSettings),
                      ),
                      SettingsTile(
                        icon: Icons.cloud_sync_outlined,
                        title: 'المزامنة السحابية',
                        onTap: () => context.push(RouteNames.cloudSync),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSizes.spaceMdLg),

                  // ═══ قسم الأدمن ═══
                  if (user?.isAdmin ?? false)
                    Column(
                      children: [
                        SettingsSection(
                          title: 'الأدمن',
                          icon: Icons.admin_panel_settings,
                          children: [
                            SettingsTile(
                              icon: Icons.dashboard,
                              title: 'لوحة التحكم',
                              subtitle: 'إدارة الورش والطلبات',
                              onTap: () => context.push('/admin'),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSizes.spaceMdLg),
                      ],
                    ),

                  // ═══ تسجيل الخروج ═══
                  SettingsSection(
                    showDividers: false,
                    children: [
                      SettingsTile(
                        icon: Icons.logout,
                        title: 'تسجيل الخروج',
                        isDestructive: true,
                        showChevron: false,
                        onTap: () => _confirmLogout(context, ref),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSizes.spaceXl),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBusinessModeCard(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
    ColorScheme scheme,
  ) {
    Future<void> applyPatch(
        AppSettings Function(AppSettings) updater, String msg) async {
      final ok =
          await ref.read(appSettingsNotifierProvider.notifier).patch(updater);
      ref.invalidate(appSettingsProvider);
      if (context.mounted && ok) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(msg),
              backgroundColor: const Color(0xFF10B981),
              duration: const Duration(seconds: 2),
            ),
          );
      }
    }

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceMd),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.tune_rounded, color: scheme.primary, size: 22),
              const SizedBox(width: 8),
              const Text(
                'نظام العمل والأقسام (وضع التشغيل)',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'اختر وضع جاهز لنشاطك أو خصص الربط بين الصيانة والمبيعات واليومية والأرباح:',
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),

          // أزرار أوضاع سريعة بضغطة واحدة
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _presetChip(
                label: 'مركز صيانة فقط',
                selected: !settings.enableSales && settings.enableMaintenance,
                onTap: () => applyPatch(
                  (s) => s.copyWith(
                    enableSales: false,
                    enableMaintenance: true,
                    linkMaintenanceToLedger: true,
                    includeMaintenanceInProfit: true,
                  ),
                  'تم التفعيل: وضع مركز صيانة فقط ✅',
                ),
              ),
              _presetChip(
                label: 'محل مبيعات فقط',
                selected: settings.enableSales && !settings.enableMaintenance,
                onTap: () => applyPatch(
                  (s) => s.copyWith(
                    enableSales: true,
                    enableMaintenance: false,
                    linkMaintenanceToLedger: false,
                    includeMaintenanceInProfit: false,
                  ),
                  'تم التفعيل: وضع محل مبيعات فقط ✅',
                ),
              ),
              _presetChip(
                label: 'صيانة + مبيعات (منفصلين)',
                selected: settings.enableSales &&
                    settings.enableMaintenance &&
                    !settings.linkMaintenanceToLedger &&
                    !settings.includeMaintenanceInProfit,
                onTap: () => applyPatch(
                  (s) => s.copyWith(
                    enableSales: true,
                    enableMaintenance: true,
                    linkMaintenanceToLedger: false,
                    includeMaintenanceInProfit: false,
                  ),
                  'تم التفعيل: صيانة ومبيعات منفصلين تماماً ✅',
                ),
              ),
              _presetChip(
                label: 'صيانة + مبيعات (مدمجين)',
                selected: settings.enableSales &&
                    settings.enableMaintenance &&
                    settings.linkMaintenanceToLedger &&
                    settings.includeMaintenanceInProfit,
                onTap: () => applyPatch(
                  (s) => s.copyWith(
                    enableSales: true,
                    enableMaintenance: true,
                    linkMaintenanceToLedger: true,
                    includeMaintenanceInProfit: true,
                  ),
                  'تم التفعيل: صيانة ومبيعات مدمجين في يومية وأرباح واحدة ✅',
                ),
              ),
            ],
          ),

          const Divider(height: 24),

          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('تفعيل قسم المبيعات والمخزن التجاري',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            subtitle: const Text('بيع الموبايلات والإكسسوارات والكاشير',
                style: TextStyle(fontSize: 11)),
            value: settings.enableSales,
            onChanged: (v) => applyPatch(
              (s) => s.copyWith(enableSales: v),
              'تم تحديث إعداد قسم المبيعات',
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('تفعيل قسم الصيانة والاستلام والتسليم',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            subtitle: const Text('إيصالات الصيانة وحالة الأجهزة والتسليم',
                style: TextStyle(fontSize: 11)),
            value: settings.enableMaintenance,
            onChanged: (v) => applyPatch(
              (s) => s.copyWith(enableMaintenance: v),
              'تم تحديث إعداد قسم الصيانة',
            ),
          ),
          if (settings.enableMaintenance) ...[
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('ترحيل تحصيل الصيانة إلى اليومية والخزن',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              subtitle: const Text(
                  'عند إيقافه تعمل الصيانة بشكل مستقل تماماً عن يومية المبيعات',
                  style: TextStyle(fontSize: 11)),
              value: settings.linkMaintenanceToLedger,
              onChanged: (v) => applyPatch(
                (s) => s.copyWith(linkMaintenanceToLedger: v),
                v
                    ? 'تم ربط تحصيل الصيانة باليومية ✅'
                    : 'تم فصل الصيانة عن اليومية ✅',
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('دمج أرباح الصيانة في صافي الربح العام',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              subtitle: const Text(
                  'عند إيقافه تظهر أرباح الصيانة في تقريرها المنفصل فقط',
                  style: TextStyle(fontSize: 11)),
              value: settings.includeMaintenanceInProfit,
              onChanged: (v) => applyPatch(
                (s) => s.copyWith(includeMaintenanceInProfit: v),
                v
                    ? 'تم دمج أرباح الصيانة في الربح العام ✅'
                    : 'تم فصل أرباح الصيانة عن أرباح المبيعات ✅',
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _presetChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    AppSettings settings,
    ColorScheme scheme,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final shopName = settings.shopName?.trim();
    final shopPhone = settings.shopPhone?.trim();

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceMd),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            scheme.primary.withValues(alpha: isDark ? 0.25 : 0.12),
            scheme.primaryContainer.withValues(
              alpha: isDark ? 0.15 : 0.08,
            ),
          ],
        ),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: scheme.primary.withValues(alpha: 0.3),
          width: AppSizes.borderMedium,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppSizes.radiusLg),
              border: Border.all(
                color: scheme.primary.withValues(alpha: 0.3),
                width: AppSizes.borderNormal,
              ),
            ),
            child: Center(
              child: settings.shopLogoUrl != null &&
                      settings.shopLogoUrl!.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                      child: Image.network(
                        settings.shopLogoUrl!,
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Icon(
                          Icons.store,
                          size: 28,
                          color: scheme.primary,
                        ),
                      ),
                    )
                  : Icon(
                      Icons.store,
                      size: 28,
                      color: scheme.primary,
                    ),
            ),
          ),
          const SizedBox(width: AppSizes.spaceSmMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shopName?.isNotEmpty == true
                      ? shopName!
                      : 'اسم الورشة غير محدد',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  shopPhone?.isNotEmpty == true
                      ? shopPhone!
                      : 'اضغط لتحديث بيانات الورشة',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.edit_outlined, color: scheme.primary),
            tooltip: 'تعديل',
            onPressed: () => context.push(RouteNames.shopInfo),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderSkeleton(ColorScheme scheme) {
    return Container(
      height: 100,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          Icons.logout,
          color: Theme.of(ctx).colorScheme.error,
          size: 40,
        ),
        title: const Text('تسجيل الخروج'),
        content: const Text(
          'هل أنت متأكد من تسجيل الخروج؟\n'
          'ستحتاج لتسجيل الدخول مرة أخرى للوصول لبياناتك.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.logout),
            label: const Text('تسجيل الخروج'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await ref.read(authProvider.notifier).signOut();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل تسجيل الخروج: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}
