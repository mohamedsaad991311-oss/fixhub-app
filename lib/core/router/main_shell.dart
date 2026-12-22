// lib/core/router/main_shell.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/settings/presentation/pages/theme_settings_page.dart';
import '../localization/locale_provider.dart';
import '../update_checker.dart';
import 'route_names.dart';

class MainShell extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;

  const MainShell({
    super.key,
    required this.navigationShell,
  });

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      UpdateChecker.checkForUpdate(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildUnifiedAppBar(context, ref, widget.navigationShell),
      drawer: _buildUnifiedDrawer(context, widget.navigationShell),
      body: widget.navigationShell,
      backgroundColor: Theme.of(context).colorScheme.surface,
    );
  }
}

class MainShellRailWrapper extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;

  const MainShellRailWrapper({
    super.key,
    required this.navigationShell,
  });

  @override
  ConsumerState<MainShellRailWrapper> createState() =>
      _MainShellRailWrapperState();
}

class _MainShellRailWrapperState extends ConsumerState<MainShellRailWrapper> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      UpdateChecker.checkForUpdate(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildUnifiedAppBar(context, ref, widget.navigationShell),
      drawer: _buildUnifiedDrawer(context, widget.navigationShell),
      body: widget.navigationShell,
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
  StatefulNavigationShell navigationShell,
) {
  final scheme = Theme.of(context).colorScheme;
  final currentIndex = navigationShell.currentIndex;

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
        // كل الأقسام الأساسية (من 0 إلى 8)
        ...List.generate(_navTitles.length, (index) {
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
        // المحافظ الإلكترونية
        ListTile(
          leading: const Icon(Icons.account_balance_wallet_outlined),
          title: const Text('المحافظ الإلكترونية'),
          subtitle: const Text('فودافون كاش، إنستا باي، الليمت والعمولة'),
          onTap: () {
            Navigator.pop(context);
            context.push(RouteNames.wallets);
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
    return 'تكة - TAKKA';
  }
}
