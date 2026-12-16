// lib/core/router/nav_tabs.dart

import 'package:flutter/material.dart';
import 'route_names.dart';

class NavTab {
  final String key;
  final String labelAr;
  final String labelEn;
  final IconData icon;
  final IconData activeIcon;
  final String route;
  final int? badgeCount;

  const NavTab({
    required this.key,
    required this.labelAr,
    required this.labelEn,
    required this.icon,
    required this.activeIcon,
    required this.route,
    this.badgeCount,
  });

  String label(String languageCode) {
    return languageCode == 'ar' ? labelAr : labelEn;
  }

  NavTab copyWith({int? badgeCount}) {
    return NavTab(
      key: key,
      labelAr: labelAr,
      labelEn: labelEn,
      icon: icon,
      activeIcon: activeIcon,
      route: route,
      badgeCount: badgeCount ?? this.badgeCount,
    );
  }
}

class NavTabs {
  NavTabs._();

  static const List<NavTab> main = [
    NavTab(
      key: 'home',
      labelAr: 'اليومية',
      labelEn: 'Home',
      icon: Icons.home_outlined,
      activeIcon: Icons.home,
      route: RouteNames.home,
    ),
    NavTab(
      key: 'shop',
      labelAr: 'المبيعات',
      labelEn: 'Sales',
      icon: Icons.storefront_outlined,
      activeIcon: Icons.storefront,
      route: '/shop',
    ),
    NavTab(
      key: 'receipts',
      labelAr: 'الإيصالات',
      labelEn: 'Receipts',
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long,
      route: RouteNames.receipts,
    ),
    NavTab(
      key: 'inventory',
      labelAr: 'مخزن الصيانة',
      labelEn: 'Repair Inventory',
      icon: Icons.build_outlined,
      activeIcon: Icons.build,
      route: RouteNames.inventory,
    ),
    NavTab(
      key: 'sales_inventory',
      labelAr: 'مخزن المبيعات',
      labelEn: 'Sales Inventory',
      icon: Icons.store_outlined,
      activeIcon: Icons.store,
      route: RouteNames.salesInventory,
    ),
    NavTab(
      key: 'expenses',
      labelAr: 'المصروفات',
      labelEn: 'Expenses',
      icon: Icons.account_balance_wallet_outlined,
      activeIcon: Icons.account_balance_wallet,
      route: RouteNames.expenses,
    ),
    NavTab(
      key: 'delivery',
      labelAr: 'التسليم',
      labelEn: 'Delivery',
      icon: Icons.local_shipping_outlined,
      activeIcon: Icons.local_shipping,
      route: RouteNames.delivery,
    ),
    NavTab(
      key: 'reports',
      labelAr: 'التقارير',
      labelEn: 'Reports',
      icon: Icons.bar_chart_outlined,
      activeIcon: Icons.bar_chart,
      route: RouteNames.reports,
    ),
    NavTab(
      key: 'wallets',
      labelAr: 'المحافظ',
      labelEn: 'Wallets',
      icon: Icons.account_balance_wallet_outlined,
      activeIcon: Icons.account_balance_wallet,
      route: RouteNames.wallets,
    ),
    NavTab(
      key: 'settings',
      labelAr: 'الإعدادات',
      labelEn: 'Settings',
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings,
      route: RouteNames.settings,
    ),
  ];

  static NavTab? byKey(String key) {
    for (final tab in main) {
      if (tab.key == key) return tab;
    }
    return null;
  }

  static NavTab? byRoute(String route) {
    for (final tab in main) {
      if (tab.route == route) return tab;
    }
    return null;
  }

  static int indexOfRoute(String route) {
    for (var i = 0; i < main.length; i++) {
      if (main[i].route == route) return i;
    }
    return -1;
  }
}