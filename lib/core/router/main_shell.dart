// lib/core/router/main_shell.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/data/models/tenant.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/settings/presentation/pages/theme_settings_page.dart';
import '../l10n/l10n_ext.dart';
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

List<String> _getNavTitles(BuildContext context) {
  final l10n = context.l10n;
  return [
    l10n.navHome,
    l10n.navSales,
    l10n.navReceipts,
    l10n.navRepairInventory,
    l10n.navSalesInventory,
    l10n.navExpenses,
    l10n.navDelivery,
    l10n.navReports,
    l10n.navSettings,
  ];
}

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

PreferredSizeWidget _buildUnifiedAppBar(
  BuildContext context,
  WidgetRef ref,
  StatefulNavigationShell navigationShell,
) {
  final scheme = Theme.of(context).colorScheme;
  final l10n = context.l10n;
  final navTitles = _getNavTitles(context);
  final currentIndex = navigationShell.currentIndex;
  final title = currentIndex < navTitles.length
      ? navTitles[currentIndex]
      : 'تكة - TAKKA';

  final auth = ref.watch(authProvider).valueOrNull;
  final isAdmin = auth?.user?.isAdmin ?? false;
  final daysLeft = auth?.subscriptionDaysLeft;
  final isExpired = auth?.isSubscriptionExpired ?? false;
  final updateInfo = ref.watch(availableUpdateProvider).valueOrNull;

  return AppBar(
    leading: Builder(
      builder: (ctx) => IconButton(
        icon: const Icon(Icons.menu),
        tooltip: l10n.tooltipMenu,
        onPressed: () => Scaffold.of(ctx).openDrawer(),
      ),
    ),
    title: Text(title),
    backgroundColor: scheme.surfaceContainer,
    actions: [
      // ─── إشعار التحديث العلوي (يظهر فقط عند وجود إصدار أحدث) ───
      if (updateInfo != null)
        IconButton(
          tooltip: l10n.updateAvailableTooltip(updateInfo.latestVersion),
          onPressed: () => UpdateChecker.checkForUpdate(context),
          icon: Badge(
            label: Text(l10n.badgeNew, style: const TextStyle(fontSize: 9)),
            backgroundColor: const Color(0xFF10B981),
            child: Icon(
              Icons.system_update_alt_rounded,
              color: scheme.primary,
            ),
          ),
        ),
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
                        ? l10n.subExpired
                        : (daysLeft == 0
                            ? l10n.subLastDay
                            : l10n.subDaysLeft(daysLeft)),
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
      IconButton(
        icon: const Icon(Icons.palette_outlined),
        tooltip: l10n.tooltipTheme,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const ThemeSettingsPage(),
            ),
          );
        },
      ),
      IconButton(
        icon: const Icon(Icons.language),
        tooltip: l10n.tooltipLanguage,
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
  final l10n = context.l10n;
  final navTitles = _getNavTitles(context);
  final currentIndex = navigationShell.currentIndex;

  final auth = ref.watch(authProvider).valueOrNull;
  final isAdmin = auth?.user?.isAdmin ?? false;
  final tenant = auth?.tenant;

  // تحديد الأوضاع المفعّلة للورشة
  final hasWallets =
      isAdmin || tenant == null || tenant.hasMode(TenantModes.wallets);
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
                l10n.appSubtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onPrimaryContainer,
                    ),
              ),
            ],
          ),
        ),
        // الأقسام الأساسية حسب الأوضاع المفعّلة
        ...List.generate(navTitles.length, (index) {
          if (!isBranchVisible(index)) return const SizedBox.shrink();
          final isSelected = currentIndex == index;
          return ListTile(
            leading: Icon(
              _navIcons[index],
              color: isSelected ? scheme.primary : null,
            ),
            title: Text(
              navTitles[index],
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
          title: Text(l10n.navSuppliers),
          subtitle: Text(l10n.navSuppliersSubtitle),
          onTap: () {
            Navigator.pop(context);
            context.push(RouteNames.suppliers);
          },
        ),
        // المحافظ الإلكترونية والمكن (تظهر فقط لو الوضع مفعّل)
        if (hasWallets)
          ListTile(
            leading: const Icon(Icons.account_balance_wallet_outlined),
            title: Text(l10n.navWallets),
            subtitle: Text(l10n.navWalletsSubtitle),
            onTap: () {
              Navigator.pop(context);
              context.push(RouteNames.wallets);
            },
          ),
        // سلة المهملات
        ListTile(
          leading: const Icon(Icons.delete_outline),
          title: Text(l10n.navRecycleBin),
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
            title: Text(
              l10n.navAdminPanel,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFF8B5CF6),
              ),
            ),
            subtitle: Text(l10n.navAdminSubtitle),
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
    final title = _titleForLocation(context, location);

    return AppBar(
      title: Text(title),
      backgroundColor: scheme.surfaceContainer,
      actions: [
        if (extraActions != null) ...extraActions,
      ],
    );
  }

  static String _titleForLocation(BuildContext context, String location) {
    final l10n = context.l10n;
    if (location.contains('/shop')) return l10n.navSales;
    if (location.contains('/receipts')) return l10n.navReceipts;
    if (location.contains('/sales-inventory')) return l10n.navSalesInventory;
    if (location.contains('/inventory')) return l10n.navRepairInventory;
    if (location.contains('/expenses')) return l10n.navExpenses;
    if (location.contains('/delivery')) return l10n.navDelivery;
    if (location.contains('/reports')) return l10n.navReports;
    if (location.contains('/settings')) return l10n.navSettings;
    if (location.contains('/suppliers')) return l10n.navSuppliers;
    return 'تكة - TAKKA';
  }
}