// lib/features/settings/presentation/pages/settings_page.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';
import 'print_settings_page.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/update_checker.dart';
import '../../../../core/utils/thermal_receipt_printer.dart';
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
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSizes.maxContentWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ═══ كارت بيانات الورشة العلوي ═══
                    settingsAsync.when(
                      data: (settings) =>
                          _buildHeader(context, settings, scheme),
                      loading: () => _buildHeaderSkeleton(scheme),
                      error: (_, __) => _buildHeaderSkeleton(scheme),
                    ),

                    const SizedBox(height: AppSizes.spaceLg),

                    // ═══ القسم الأول: المحل والحساب ═══
                    SettingsSection(
                      title: 'المحل والحساب',
                      icon: Icons.store_outlined,
                      children: [
                        SettingsTile(
                          icon: Icons.store,
                          title: 'معلومات الورشة / المحل',
                          subtitle: 'الاسم، الرقم، العنوان، والشعار',
                          onTap: () => context.push(RouteNames.shopInfo),
                        ),
                        SettingsTile(
                          icon: Icons.workspace_premium_outlined,
                          title: 'الاشتراك والتفعيل',
                          subtitle: 'حالة الاشتراك والأيام المتبقية',
                          onTap: () => context.push(RouteNames.subscription),
                        ),
                        SettingsTile(
                          icon: Icons.group_add_outlined,
                          title: 'فريق العمل ودعوات الموظفين',
                          subtitle: 'إدارة دعوات الانضمام للورشة',
                          onTap: () => context.push('/invitations'),
                        ),
                        SettingsTile(
                          icon: Icons.chat_outlined,
                          title: 'إعدادات الواتساب',
                          subtitle: 'الرقم وقوالب رسائل العملاء',
                          onTap: () =>
                              context.push(RouteNames.whatsappSettings),
                        ),
                        SettingsTile(
  icon: Icons.print_outlined,
  title: 'إعدادات الطباعة الحرارية',
  subtitle: 'الخط، طول الورقة، الهوامش، الحقول، والـ QR',
  onTap: () => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => const PrintSettingsPage(),
    ),
  ),
),
                      ],
                    ),

                    const SizedBox(height: AppSizes.spaceMdLg),

                    // ═══ القسم الثاني: التطبيق والبيانات ═══
                    SettingsSection(
                      title: 'التطبيق والبيانات',
                      icon: Icons.settings_outlined,
                      children: [
                        SettingsTile(
                          icon: Icons.color_lens_outlined,
                          title: 'المظهر والثيم',
                          subtitle: 'الألوان والوضع الفاتح / الداكن',
                          onTap: () => context.push(RouteNames.themeSettings),
                        ),
                        SettingsTile(
                          icon: Icons.language,
                          title: 'اللغة',
                          subtitle: 'العربية / English',
                          onTap: () =>
                              context.push(RouteNames.languageSettings),
                        ),
                        SettingsTile(
                          icon: Icons.lock_outline,
                          title: 'الأمان والقفل',
                          subtitle: 'رمز PIN والبصمة',
                          onTap: () =>
                              context.push(RouteNames.securitySettings),
                        ),
                        SettingsTile(
                          icon: Icons.cloud_upload_outlined,
                          title: 'النسخ الاحتياطي والمزامنة',
                          subtitle: 'حفظ واستعادة بياناتك سحابياً',
                          onTap: () => context.push(RouteNames.backupSettings),
                        ),
                        SettingsTile(
                          icon: Icons.system_update_alt_rounded,
                          title: 'تحديث البرنامج',
                          subtitle: 'التحقق من وجود إصدار جديد وتثبيته',
                          onTap: () => UpdateChecker.checkForUpdate(context),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppSizes.spaceMdLg),

                    // ═══ قسم الأدمن (حصرياً للمالك فقط) ═══
                    if (user?.isAdmin ?? false) ...[
                      SettingsSection(
                        title: 'الأدمن',
                        icon: Icons.admin_panel_settings,
                        children: [
                          SettingsTile(
                            icon: Icons.dashboard,
                            title: 'لوحة تحكم الأدمن',
                            subtitle: 'إدارة الورش، الاشتراكات، والأوضاع',
                            onTap: () => context.push('/admin'),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSizes.spaceMdLg),
                    ],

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
            ),
          );
        },
      ),
    );
  }

  Future<void> _showPrintMarginDialog(BuildContext context) async {
    var marginMm = await ThermalReceiptPrinter.getBottomMarginMm();
    final printers = await Printing.listPrinters();
    var selectedName = await ThermalReceiptPrinter.getSelectedPrinterName();
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('إعدادات الطباعة وطول الورقة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'اختر الطابعة:',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String?>(
                value: printers.any((p) => p.name == selectedName)
                    ? selectedName
                    : null,
                isExpanded: true,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('الطابعة الافتراضية للنظام'),
                  ),
                  ...printers.map(
                    (p) => DropdownMenuItem<String?>(
                      value: p.name,
                      child: Text(
                        p.isDefault ? '${p.name} (افتراضية)' : p.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: (v) => setDialogState(() => selectedName = v),
              ),
              const SizedBox(height: 16),
              const Text(
                'الهامش السفلي الفارغ بعد نهاية الإيصال (بالمليمتر):',
              ),
              const SizedBox(height: 8),
              Text(
                '${marginMm.toStringAsFixed(0)} مم',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Slider(
                value: marginMm,
                min: 0,
                max: 30,
                divisions: 30,
                label: '${marginMm.toStringAsFixed(0)} مم',
                onChanged: (v) => setDialogState(() => marginMm = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () async {
                await ThermalReceiptPrinter.setBottomMarginMm(marginMm);
                await ThermalReceiptPrinter.setSelectedPrinterName(
                  selectedName,
                );
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'تم الحفظ — الطابعة: ${selectedName ?? "الافتراضية"} | الهامش: ${marginMm.toStringAsFixed(0)} مم',
                    ),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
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

    return InkWell(
      onTap: () => context.push(RouteNames.shopInfo),
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      child: Container(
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
              width: 56,
              height: 56,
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
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Icon(
                            Icons.store,
                            size: 26,
                            color: scheme.primary,
                          ),
                        ),
                      )
                    : Icon(
                        Icons.store,
                        size: 26,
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
            Icon(Icons.edit_outlined, color: scheme.primary),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderSkeleton(ColorScheme scheme) {
    return Container(
      height: 88,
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
