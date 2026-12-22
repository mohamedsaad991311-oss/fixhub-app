// lib/shared/widgets/adaptive_nav_bar.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_breakpoints.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/localization/locale_provider.dart';
import '../../core/router/nav_tabs.dart';
import '../../core/services/settings_service.dart';
import '../../features/settings/data/models/app_settings.dart';

class AdaptiveNavBar extends ConsumerWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final Map<String, int>? badges;

  const AdaptiveNavBar({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    this.badges,
  });

  static const Set<String> _salesKeys = {'shop', 'sales_inventory'};
  static const Set<String> _maintenanceKeys = {
    'receipts',
    'inventory',
    'delivery',
  };

  List<MapEntry<int, NavTab>> _visibleEntries(AppSettings settings) {
    final entries = <MapEntry<int, NavTab>>[];
    for (var i = 0; i < NavTabs.main.length; i++) {
      final tab = NavTabs.main[i];
      if (!settings.enableSales && _salesKeys.contains(tab.key)) continue;
      if (!settings.enableMaintenance && _maintenanceKeys.contains(tab.key)) {
        continue;
      }
      entries.add(MapEntry(i, tab));
    }
    return entries;
  }

  int _visibleIndexForOriginal(
      List<MapEntry<int, NavTab>> entries, int originalIndex) {
    final found = entries.indexWhere((e) => e.key == originalIndex);
    return found >= 0 ? found : 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings =
        ref.watch(appSettingsNotifierProvider).valueOrNull ?? AppSettings.empty;
    final visibleEntries = _visibleEntries(settings);
    final device = AppBreakpoints.getDeviceType(context);

    switch (device) {
      case DeviceType.mobile:
        return _buildBottomBar(context, ref, visibleEntries);
      case DeviceType.tablet:
        return _buildRail(context, ref, visibleEntries, extended: false);
      case DeviceType.desktop:
      case DeviceType.wide:
      case DeviceType.ultraWide:
        return _buildRail(context, ref, visibleEntries, extended: true);
    }
  }

  Widget _buildBottomBar(
    BuildContext context,
    WidgetRef ref,
    List<MapEntry<int, NavTab>> visibleEntries,
  ) {
    final locale = ref.watch(localeProvider);
    final langCode = locale.languageCode;
    final safeSelected = _visibleIndexForOriginal(visibleEntries, currentIndex);

    return NavigationBar(
      selectedIndex: safeSelected,
      onDestinationSelected: (visibleIdx) {
        if (visibleIdx >= 0 && visibleIdx < visibleEntries.length) {
          onTabSelected(visibleEntries[visibleIdx].key);
        }
      },
      destinations: visibleEntries.map((entry) {
        final tab = entry.value;
        final badge = badges?[tab.key];
        return NavigationDestination(
          icon: _withBadge(Icon(tab.icon), badge, context),
          selectedIcon: _withBadge(Icon(tab.activeIcon), badge, context),
          label: tab.label(langCode),
        );
      }).toList(),
    );
  }

  Widget _buildRail(
    BuildContext context,
    WidgetRef ref,
    List<MapEntry<int, NavTab>> visibleEntries, {
    required bool extended,
  }) {
    final locale = ref.watch(localeProvider);
    final langCode = locale.languageCode;
    final scheme = Theme.of(context).colorScheme;
    final safeSelected = _visibleIndexForOriginal(visibleEntries, currentIndex);

    return NavigationRail(
      selectedIndex: safeSelected,
      onDestinationSelected: (visibleIdx) {
        if (visibleIdx >= 0 && visibleIdx < visibleEntries.length) {
          onTabSelected(visibleEntries[visibleIdx].key);
        }
      },
      extended: extended,
      minWidth: extended ? null : AppSizes.navRailWidth,
      minExtendedWidth: extended ? AppSizes.sidebarWidth : null,
      labelType:
          extended ? NavigationRailLabelType.none : NavigationRailLabelType.all,
      leading: extended
          ? Padding(
              padding: const EdgeInsets.all(AppSizes.spaceLg),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset(
                      'assets/icon/takka_logo.png',
                      width: AppSizes.iconLg,
                      height: AppSizes.iconLg,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: AppSizes.spaceSm),
                  Text(
                    'تكة - TAKKA',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.symmetric(
                vertical: AppSizes.spaceMd,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  'assets/icon/takka_logo.png',
                  width: AppSizes.iconLg,
                  height: AppSizes.iconLg,
                  fit: BoxFit.cover,
                ),
              ),
            ),
      trailing: extended
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(bottom: AppSizes.spaceMd),
              child: IconButton(
                icon: const Icon(Icons.language),
                tooltip: 'تغيير اللغة',
                onPressed: () {
                  ref.read(localeProvider.notifier).toggleLocale();
                },
              ),
            ),
      destinations: visibleEntries.map((entry) {
        final tab = entry.value;
        final badge = badges?[tab.key];
        return NavigationRailDestination(
          icon: _withBadge(Icon(tab.icon), badge, context),
          selectedIcon: _withBadge(
            Icon(tab.activeIcon),
            badge,
            context,
            isSelected: true,
          ),
          label: Text(tab.label(langCode)),
          padding: extended
              ? const EdgeInsets.symmetric(
                  horizontal: AppSizes.spaceMd,
                  vertical: AppSizes.spaceXs,
                )
              : null,
        );
      }).toList(),
    );
  }

  Widget _withBadge(
    Widget icon,
    int? count,
    BuildContext context, {
    bool isSelected = false,
  }) {
    if (count == null || count <= 0) return icon;

    return Badge(
      label: Text(
        count > 99 ? '99+' : '$count',
        style: const TextStyle(fontSize: 10),
      ),
      backgroundColor: Theme.of(context).colorScheme.error,
      textColor: Theme.of(context).colorScheme.onError,
      child: icon,
    );
  }
}

class AdaptiveNavBarWrapper extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final Widget body;
  final Map<String, int>? badges;
  final PreferredSizeWidget? appBar;

  const AdaptiveNavBarWrapper({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    required this.body,
    this.badges,
    this.appBar,
  });

  @override
  Widget build(BuildContext context) {
    final device = AppBreakpoints.getDeviceType(context);
    final isMobile = device == DeviceType.mobile;

    if (isMobile) {
      return Scaffold(
        appBar: appBar,
        body: body,
        bottomNavigationBar: AdaptiveNavBar(
          currentIndex: currentIndex,
          onTabSelected: onTabSelected,
          badges: badges,
        ),
      );
    }

    return Scaffold(
      appBar: appBar,
      body: Row(
        children: [
          AdaptiveNavBar(
            currentIndex: currentIndex,
            onTabSelected: onTabSelected,
            badges: badges,
          ),
          const VerticalDivider(width: 1),
          Expanded(child: body),
        ],
      ),
    );
  }
}