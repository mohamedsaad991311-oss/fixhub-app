// lib/core/router/main_shell.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/data/models/tenant.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/settings/presentation/pages/theme_settings_page.dart';
import '../localization/locale_provider.dart';
import '../update_checker.dart';
import 'route_names.dart';

/// مزود يفحص وجود تحديث جديد مرة واحدة ويخزّنه ليظهر كإشعار علوي غير مزعج
final availableUpdateProvider = FutureProvider<UpdateInfo?>((ref) async {
  return UpdateChecker.getAvailableUpdate();
});

class MainShell extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const MainShell({
    super.key,
    required this.navigationShell,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: _buildUnifiedAppBar(context, ref, navigationShell),
      drawer: _buildUnifiedDrawer(context, ref, navigationShell),
      body: navigationShell,
      backgroundColor: Theme.of(context).colorScheme.surface,
    );
  }
}

class MainShellRailWrapper extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const MainShellRailWrapper({
    super.key,
    required this.navigationShell,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: _buildUnifiedAppBar(context, ref, navigationShell),
      drawer: _buildUnifiedDrawer(context, ref, navigationShell),
      body: navigationShell,
      backgroundColor: Theme.of(context).colorScheme.surface,
    );
  }
}

const _navTitles = [
  'الرئيسية',
  'المبيعات',
  'الإيصالات',
  'مخزن الصيانة',
  'مخزن المبيعات',
  'المصاريف',
  'التسليم',
  'التقارير',
  'الإعدادات',
];

const _navIcons = [
  Icons.dashboard_outlined,
  Icons.point_of_sale_outlined,
  Icons.receipt_long_outlined,
  Icons.build_outlined,
  Icons.inventory_2_outlined,
  Icons.money_off_outlined,
  Icons.local_shipping_outlined,
  Icons.bar_chart_outlined,
  Icons.settings_outlined,
];

/// نافذة إشعارات النظام الموحّدة (التحديثات + الاشتراك + تنبيهات التطبيق)
void _showSystemNotificationsDialog(
  BuildContext context, {
  required UpdateInfo? updateInfo,
  required int? daysLeft,
  required bool isExpired,
  required bool isAdmin,
}) {
  final hasSubAlert =
      !isAdmin && daysLeft != null && (isExpired || daysLeft <= 7);

  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.notifications_active, color: Colors.blue),
          SizedBox(width: 8),
          Expanded(child: Text('إشعارات النظام')),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (updateInfo != null)
                ListTile(
                  leading: const Icon(Icons.system_update_alt_rounded,
                      color: Color(0xFF10B981)),
                  title: Text('تحديث جديد متاح (${updateInfo.latestVersion})'),
                  subtitle: const Text('اضغط لتحميل وتثبيت أحدث إصدار من تكة'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () {
                    Navigator.pop(ctx);
                    UpdateChecker.checkForUpdate(context);
                  },
                ),
              if (hasSubAlert)
                ListTile(
                  leading: Icon(
                    isExpired
                        ? Icons.error_outline
                        : Icons.hourglass_bottom_rounded,
                    color: isExpired
                        ? const Color(0xFFEF4444)
                        : const Color(0xFFF59E0B),
                  ),
                  title: Text(
                    isExpired
                        ? 'انتهى الاشتراك'
                        : (daysLeft == 0
                            ? 'آخر يوم في الاشتراك'
                            : 'متبقي $daysLeft يوم في الاشتراك'),
                  ),
                  subtitle: const Text('اضغط لعرض تفاصيل الاشتراك والتجديد'),
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push(RouteNames.subscription);
                  },
                ),
              if (updateInfo == null && !hasSubAlert)
                const ListTile(
                  leading: Icon(Icons.check_circle, color: Colors.green),
                  title: Text('لا توجد إشعارات جديدة'),
                  subtitle:
                      Text('النظام والتطبيق يعملان بأحدث إصدار وبشكل طبيعي.'),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('إغلاق'),
        ),
      ],
    ),
  );
}

PreferredSizeWidget _buildUnifiedAppBar(
  BuildContext context,
  WidgetRef ref,
  StatefulNavigationShell navigationShell,
) {
  final scheme = Theme.of(context).colorScheme;
  final currentIndex = navigationShell.currentIndex;
  final title = currentIndex < _navTitles.length
      ? _navTitles[currentIndex]
      : 'تكة - TAKKA';

  final auth = ref.watch(authProvider).valueOrNull;
  final isAdmin = auth?.user?.isAdmin ?? false;
  final daysLeft = auth?.subscriptionDaysLeft;
  final isExpired = auth?.isSubscriptionExpired ?? false;
  final updateInfo = ref.watch(availableUpdateProvider).valueOrNull;

  final notifCount = (updateInfo != null ? 1 : 0) +
      ((!isAdmin && daysLeft != null && (isExpired || daysLeft <= 7)) ? 1 : 0);

  return AppBar(
    leading: Builder(
      builder: (ctx) => IconButton(
        icon: const Icon(Icons.menu),
        tooltip: 'القائمة',
        onPressed: () => Scaffold.of(ctx).openDrawer(),
      ),
    ),
    title: Text(title),
    backgroundColor: scheme.surfaceContainer,
    actions: [
      // ─── عداد الأيام المتبقية للاشتراك / الفترة التجريبية ───
      if (!isAdmin && daysLeft != null) ...[
        Center(
          child: InkWell(
            onTap: () => context.push(RouteNames.subscription),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: (isExpired
                        ? const Color(0xFFEF4444)
                        : (daysLeft <= 7
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFF10B981)))
                    .withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isExpired
                      ? const Color(0xFFEF4444)
                      : (daysLeft <= 7
                          ? const Color(0xFFF59E0B)
                          : const Color(0xFF10B981)),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isExpired
                        ? Icons.error_outline
                        : Icons.hourglass_bottom_rounded,
                    size: 14,
                    color: isExpired
                        ? const Color(0xFFEF4444)
                        : (daysLeft <= 7
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFF10B981)),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    isExpired
                        ? 'انتهى الاشتراك'
                        : (daysLeft == 0 ? 'آخر يوم' : 'متبقي $daysLeft يوم'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isExpired
                          ? const Color(0xFFEF4444)
                          : (daysLeft <= 7
                              ? const Color(0xFFF59E0B)
                              : const Color(0xFF10B981)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
      ],
      // ─── 1) جرس إشعارات النظام ───
      IconButton(
        tooltip: 'إشعارات النظام',
        onPressed: () => _showSystemNotificationsDialog(
          context,
          updateInfo: updateInfo,
          daysLeft: daysLeft,
          isExpired: isExpired,
          isAdmin: isAdmin,
        ),
        icon: notifCount > 0
            ? Badge(
                label:
                    Text('$notifCount', style: const TextStyle(fontSize: 10)),
                backgroundColor: updateInfo != null
                    ? const Color(0xFF10B981)
                    : const Color(0xFFEF4444),
                child: const Icon(Icons.notifications_outlined),
              )
            : const Icon(Icons.notifications_outlined),
      ),
      // ─── 2) إعدادات المظهر ───
      IconButton(
        icon: const Icon(Icons.palette_outlined),
        tooltip: 'إعدادات المظهر',
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const ThemeSettingsPage(),
            ),
          );
        },
      ),
      // ─── 3) تغيير اللغة ───
      IconButton(
        icon: const Icon(Icons.language),
        tooltip: 'تغيير اللغة',
        onPressed: () {
          ref.read(localeProvider.notifier).toggleLocale();
        },
      ),
    ],
  );
}

Widget _buildUnifiedDrawer(
  BuildContext context,
  WidgetRef ref,
  StatefulNavigationShell navigationShell,
) {
  final scheme = Theme.of(context).colorScheme;
  final currentIndex = navigationShell.currentIndex;

  final auth = ref.watch(authProvider).valueOrNull;
  final isAdmin = auth?.user?.isAdmin ?? false;
  final tenant = auth?.tenant;

  // تحديد الأوضاع المفعّلة للورشة
  final hasSales = isAdmin ||
      tenant == null ||
      tenant.hasMode(TenantModes.salesOnly) ||
      tenant.hasMode(TenantModes.separated) ||
      tenant.hasMode(TenantModes.integrated);
  final hasMaintenance = isAdmin ||
      tenant == null ||
      tenant.hasMode(TenantModes.maintenanceOnly) ||
      tenant.hasMode(TenantModes.separated) ||
      tenant.hasMode(TenantModes.integrated);

  bool isBranchVisible(int index) {
    // 1: المبيعات، 4: مخزن المبيعات
    if (index == 1 || index == 4) return hasSales;
    // 2: الإيصالات، 3: مخزن الصيانة، 6: التسليم
    if (index == 2 || index == 3 || index == 6) return hasMaintenance;
    // 0: الرئيسية، 5: المصاريف، 7: التقارير، 8: الإعدادات
    return true;
  }

  return Drawer(
    child: ListView(
      padding: EdgeInsets.zero,
      children: [
        DrawerHeader(
          decoration: BoxDecoration(color: scheme.primaryContainer),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  'assets/icon/takka_logo.png',
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'تكة - TAKKA',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: scheme.onPrimaryContainer,
                    ),
              ),
              Text(
                'إدارة المحل والصيانة',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onPrimaryContainer,
                    ),
              ),
            ],
          ),
        ),
        // الأقسام الأساسية حسب الأوضاع المفعّلة
        ...List.generate(_navTitles.length, (index) {
          if (!isBranchVisible(index)) return const SizedBox.shrink();
          final isSelected = currentIndex == index;
          return ListTile(
            leading: Icon(
              _navIcons[index],
              color: isSelected ? scheme.primary : null,
            ),
            title: Text(
              _navTitles[index],
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? scheme.primary : null,
              ),
            ),
            selected: isSelected,
            selectedTileColor: scheme.primaryContainer.withValues(alpha: 0.4),
            onTap: () {
              Navigator.pop(context);
              navigationShell.goBranch(
                index,
                initialLocation: index == currentIndex,
              );
            },
          );
        }),
        const Divider(),
        // الموردين (فواتير الشراء، الدفعات، المرتجعات)
        ListTile(
          leading: const Icon(Icons.groups_outlined),
          title: const Text('الموردين'),
          subtitle: const Text('فواتير الشراء، الدفعات، والمرتجعات'),
          onTap: () {
            Navigator.pop(context);
            context.push(RouteNames.suppliers);
          },
        ),
        // سلة المهملات
        ListTile(
          leading: const Icon(Icons.delete_outline),
          title: const Text('سلة المهملات'),
          onTap: () {
            Navigator.pop(context);
            context.push(RouteNames.recycleBin);
          },
        ),
        // لوحة الأدمن (حصرياً لحساب الأدمن فقط)
        if (isAdmin) ...[
          const Divider(),
          ListTile(
            leading: const Icon(
              Icons.admin_panel_settings_outlined,
              color: Color(0xFF8B5CF6),
            ),
            title: const Text(
              'لوحة الأدمن',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFF8B5CF6),
              ),
            ),
            subtitle: const Text('إدارة الورش، الاشتراكات، والأوضاع'),
            onTap: () {
              Navigator.pop(context);
              context.push('/admin');
            },
          ),
        ],
      ],
    ),
  );
}

class AppBarBuilder {
  AppBarBuilder._();

  static PreferredSizeWidget? build(
    BuildContext context, {
    required String location,
    List<Widget>? extraActions,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final title = _titleForLocation(location);

    return AppBar(
      title: Text(title),
      backgroundColor: scheme.surfaceContainer,
      actions: [
        if (extraActions != null) ...extraActions,
      ],
    );
  }

  static String _titleForLocation(String location) {
    if (location.contains('/shop')) return 'المبيعات';
    if (location.contains('/receipts')) return 'الإيصالات';
    if (location.contains('/sales-inventory')) return 'مخزن المبيعات';
    if (location.contains('/inventory')) return 'مخزن الصيانة';
    if (location.contains('/expenses')) return 'المصاريف';
    if (location.contains('/delivery')) return 'التسليم';
    if (location.contains('/reports')) return 'التقارير';
    if (location.contains('/settings')) return 'الإعدادات';
    if (location.contains('/suppliers')) return 'الموردين';
    return 'تكة - TAKKA';
  }
}
