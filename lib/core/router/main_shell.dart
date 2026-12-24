import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../constants/app_breakpoints.dart';
import '../localization/locale_provider.dart';
import '../services/settings_service.dart';
import '../../features/settings/data/models/app_settings.dart';
import '../../shared/widgets/adaptive_nav_bar.dart';
import 'nav_tabs.dart';

class MainShell extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;
  const MainShell({super.key, required this.navigationShell});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMobile = AppBreakpoints.isMobile(context);
    return Scaffold(
      appBar: isMobile ? AppBar(title: const Text('FixHub'), centerTitle: true) : null,
      drawer: isMobile ? _FixHubMobileDrawer(currentIndex: navigationShell.currentIndex, onSelectIndex: (index) => _onTabSelected(context, index)) : null,
      body: navigationShell,
      backgroundColor: Theme.of(context).colorScheme.surface,
    );
  }
  void _onTabSelected(BuildContext context, int index) {
    Navigator.of(context).pop();
    navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);
  }
}

class _FixHubMobileDrawer extends ConsumerWidget {
  final int currentIndex;
  final ValueChanged<int> onSelectIndex;
  const _FixHubMobileDrawer({required this.currentIndex, required this.onSelectIndex});
  static const Set<String> _salesKeys = {'shop', 'sales_inventory'};
  static const Set<String> _maintenanceKeys = {'receipts', 'inventory', 'delivery'};
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsNotifierProvider).valueOrNull ?? AppSettings.empty;
    final langCode = ref.watch(localeProvider).languageCode;
    final scheme = Theme.of(context).colorScheme;
    final entries = <MapEntry<int, NavTab>>[];
    for (var i = 0; i < NavTabs.main.length; i++) {
      final tab = NavTabs.main[i];
      if (!settings.enableSales && _salesKeys.contains(tab.key)) continue;
      if (!settings.enableMaintenance && _maintenanceKeys.contains(tab.key)) continue;
      entries.add(MapEntry(i, tab));
    }
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              color: scheme.primaryContainer,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.build_circle_outlined, size: 34, color: scheme.onPrimaryContainer),
                  const SizedBox(height: 10),
                  Text('FixHub', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: scheme.onPrimaryContainer)),
                  const SizedBox(height: 4),
                  Text(langCode == 'ar' ? 'إدارة المبيعات والصيانة' : 'Sales & Workshop Hub', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onPrimaryContainer)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                itemCount: entries.length,
                itemBuilder: (context, idx) {
                  final entry = entries[idx];
                  final selected = entry.key == currentIndex;
                  final label = entry.value.label(langCode);
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                    child: ListTile(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      selected: selected,
                      selectedTileColor: scheme.secondaryContainer,
                      leading: Icon(selected ? entry.value.activeIcon : entry.value.icon),
                      title: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: selected ? FontWeight.bold : FontWeight.w500)),
                      onTap: () => onSelectIndex(entry.key),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MainShellRailWrapper extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;
  const MainShellRailWrapper({super.key, required this.navigationShell});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMobile = AppBreakpoints.getDeviceType(context) == DeviceType.mobile;
    if (isMobile) {
      return Scaffold(
        appBar: AppBar(title: const Text('FixHub')),
        drawer: _FixHubMobileDrawer(
          currentIndex: navigationShell.currentIndex,
          onSelectIndex: (index) {
            Navigator.of(context).pop();
            navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);
          },
        ),
        body: navigationShell,
      );
    }
    return Scaffold(
      body: Row(
        children: [
          AdaptiveNavBar(
            currentIndex: navigationShell.currentIndex,
            onTabSelected: (index) => navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex),
          ),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }
}