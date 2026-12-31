import 'package:flutter/foundation.dart';
// lib/features/home/presentation/pages/home_dashboard_page.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/thermal_receipt_printer.dart';
import '../../../../services/print_queue_service.dart';
import '../../../auth/data/models/tenant.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../inventory/presentation/pages/inventory_list_page.dart';
import '../../../receipts/data/models/receipt.dart';
import '../../data/models/dashboard_stats.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/low_stock_alert_card.dart';
import '../widgets/quick_actions_bar.dart';
import '../widgets/recent_receipts_card.dart';
import '../widgets/revenue_chart_card.dart';
import '../widgets/stats_grid.dart';

class HomeDashboardPage extends ConsumerStatefulWidget {
  const HomeDashboardPage({super.key});

  @override
  ConsumerState<HomeDashboardPage> createState() => _HomeDashboardPageState();
}

class _HomeDashboardPageState extends ConsumerState<HomeDashboardPage> {
  static const _maintenanceModes = [
    TenantModes.maintenanceOnly,
    TenantModes.separated,
    TenantModes.integrated,
  ];

  static const _salesModes = [
    TenantModes.salesOnly,
    TenantModes.separated,
    TenantModes.integrated,
  ];

  final _printQueueService = PrintQueueService();
  bool _printListenerStarted = false;

  @override
  void initState() {
    super.initState();
    _initCloudPrintListener();
  }

  void _initCloudPrintListener() {
    if (kIsWeb || !Platform.isWindows || _printListenerStarted) return;

    final authState = ref.read(authProvider).valueOrNull;
    final workshopId = authState?.tenant?.id;
    if (workshopId == null || workshopId.isEmpty) return;

    _printListenerStarted = true;
    _printQueueService.startListeningOnWindows(
      workshopId: workshopId,
      onPrint: (receiptType, payload) async {
        final receipt = Receipt.fromJson(payload);
        final settings = await ref.read(settingsServiceProvider).getSettings();
        await ThermalReceiptPrinter.printRepairReceipt(
          receipt: receipt,
          settings: settings,
          isCommercial: receiptType == 'trade' || receipt.isCommercial,
        );
      },
    );
  }

  @override
  void dispose() {
    _printQueueService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider).valueOrNull;
    if (!kIsWeb && Platform.isWindows &&
        !_printListenerStarted &&
        authState?.tenant?.id != null) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _initCloudPrintListener());
    }
    final statsAsync = ref.watch(dashboardProvider);
    final stats = statsAsync.valueOrNull ?? DashboardStats.empty;
    final isLoading = statsAsync.isLoading;

    // ?? ?????? ??? auth ?????? ??? ??? ??????? ???? ??????? ??? ?? ????
    if (!kIsWeb && Platform.isWindows &&
        !_printListenerStarted &&
        authState?.tenant?.id != null) {
      _initCloudPrintListener();
    }

    final isSubscriptionValid = authState?.isSubscriptionValid ?? true;
    final isExpired = authState?.isSubscriptionExpired ?? false;
    final isTenantActive = authState?.isTenantActive ?? true;

    final hasMaintenance = authState == null
        ? true
        : _maintenanceModes.any((m) => authState.hasMode(m));
    final hasSales =
        authState == null ? true : _salesModes.any((m) => authState.hasMode(m));
    final hasInventory = hasMaintenance || hasSales;

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(authProvider.notifier).refresh();
        await ref.read(dashboardProvider.notifier).refresh();
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // Header
          SliverToBoxAdapter(
            child: _WelcomeHeader(
              fullName: authState?.user?.fullName ?? '??????',
              tenantName: authState?.tenant?.name ?? '',
            ),
          ),

          // ???? ????? ?? ?????? ???? ?? ???????? ?????
          if (!isSubscriptionValid)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.spaceMd,
                  AppSizes.spaceSm,
                  AppSizes.spaceMd,
                  0,
                ),
                child: _SubscriptionWarningBanner(
                  isExpired: isExpired,
                  isTenantActive: isTenantActive,
                ),
              ),
            ),

          // Content
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.spaceMd,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const SizedBox(height: AppSizes.spaceSm),

                // Stats Grid
                StatsGrid(
                  stats: stats,
                  onTapActive: () {
                    if (!_canAccess(
                      context,
                      authState,
                      requireAnyOf: _maintenanceModes,
                      modeLabel: '???????',
                    )) {
                      return;
                    }
                    _goToReceipts(context, onlyActive: true);
                  },
                  onTapReady: () {
                    if (!_canAccess(
                      context,
                      authState,
                      requireAnyOf: _maintenanceModes,
                      modeLabel: '???????',
                    )) {
                      return;
                    }
                    _goToReceipts(context, status: 'ready');
                  },
                ),

                const SizedBox(height: AppSizes.spaceMd),

                // Quick Actions
                const _SectionTitle(title: '??????? ?????'),
                const SizedBox(height: AppSizes.spaceSm),
                QuickActionsBar(
                  onNewReceipt: () {
                    if (!_canAccess(
                      context,
                      authState,
                      requireAnyOf: _maintenanceModes,
                      modeLabel: '???????',
                    )) {
                      return;
                    }
                    _goToNewReceipt(context);
                  },
                  onPos: () {
                    if (!_canAccess(
                      context,
                      authState,
                      requireAnyOf: _salesModes,
                      modeLabel: '????????',
                    )) {
                      return;
                    }
                    context.push(RouteNames.pos);
                  },
                  onAddInventory: () {
                    if (!_canAccess(
                      context,
                      authState,
                      requireAnyOf: const [
                        ..._maintenanceModes,
                        TenantModes.salesOnly,
                      ],
                      modeLabel: '??????',
                    )) {
                      return;
                    }
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => InventoryListPage(
                          isShopMode: !hasMaintenance && hasSales,
                        ),
                      ),
                    );
                  },
                  onAddExpense: () {
                    if (!_canAccess(context, authState)) return;
                    context.push(RouteNames.expenses);
                  },
                  onSupplierInvoice: () {
                    if (!_canAccess(context, authState)) return;
                    context.push(RouteNames.suppliers);
                  },
                ),

                const SizedBox(height: AppSizes.spaceMd),

                // Revenue Chart
                RevenueChartCard(
                  dailyRevenue: _mockDailyRevenue(stats.monthRevenue),
                ),

                if (hasInventory) ...[
                  const SizedBox(height: AppSizes.spaceMd),
                  // Low Stock
                  LowStockAlertCard(
                    items: stats.lowStockItems,
                    totalLowStock: stats.lowStockCount,
                    totalOutOfStock: stats.outOfStockCount,
                    onViewAll: () {
                      if (!_canAccess(context, authState)) return;
                      context.push(RouteNames.inventory);
                    },
                  ),
                ],

                if (hasMaintenance) ...[
                  const SizedBox(height: AppSizes.spaceMd),
                  // Recent Receipts
                  RecentReceiptsCard(
                    receipts: stats.recentReceipts,
                    onViewAll: () {
                      if (!_canAccess(
                        context,
                        authState,
                        requireAnyOf: _maintenanceModes,
                        modeLabel: '???????',
                      )) {
                        return;
                      }
                      context.push(RouteNames.receipts);
                    },
                    onTapReceipt: (r) {
                      if (!_canAccess(
                        context,
                        authState,
                        requireAnyOf: _maintenanceModes,
                        modeLabel: '???????',
                      )) {
                        return;
                      }
                      context.push('${RouteNames.receipts}/${r.id}');
                    },
                  ),
                ],

                const SizedBox(height: AppSizes.spaceXl),

                if (isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  ),

                const SizedBox(height: AppSizes.spaceLg),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  // ?????? ?? ???? ???????? ???????? ????????
  bool _canAccess(
    BuildContext context,
    AuthState? authState, {
    List<String>? requireAnyOf,
    String? modeLabel,
  }) {
    if (authState == null) return true;

    if (!authState.isTenantActive) {
      _showBlockedSnack(context, '???? ?????? ???? ??????. ????? ?? ???????.');
      return false;
    }

    if (authState.isSubscriptionExpired) {
      _showBlockedSnack(
        context,
        '????? ??? ???????. ???? ??????? ?? ??????? ???????.',
      );
      return false;
    }

    if (requireAnyOf != null && requireAnyOf.isNotEmpty) {
      final allowedAny = requireAnyOf.any((m) => authState.hasMode(m));
      if (!allowedAny) {
        _showBlockedSnack(
          context,
          '??? ${modeLabel ?? ''} ??? ????? ?? ????? ???????.',
        );
        return false;
      }
    }

    return true;
  }

  void _showBlockedSnack(BuildContext context, String message) {
    final scheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
          backgroundColor: scheme.error,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  // ACTIONS

  void _goToNewReceipt(BuildContext context) {
    context.push(RouteNames.receivingWizard);
  }

  void _goToReceipts(
    BuildContext context, {
    String? status,
    bool onlyActive = false,
  }) {
    context.push(RouteNames.receipts);
  }

  // MOCK DATA
  List<double> _mockDailyRevenue(double monthRevenue) {
    if (monthRevenue <= 0) return List.filled(7, 0);
    final avg = monthRevenue / 30;
    return [
      avg * 0.7,
      avg * 1.1,
      avg * 0.9,
      avg * 1.3,
      avg * 0.6,
      avg * 1.4,
      avg * 1.0,
    ];
  }
}

// SUBSCRIPTION WARNING BANNER

class _SubscriptionWarningBanner extends StatelessWidget {
  const _SubscriptionWarningBanner({
    required this.isExpired,
    required this.isTenantActive,
  });

  final bool isExpired;
  final bool isTenantActive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final title = !isTenantActive
        ? '?????? ???? ??????'
        : isExpired
            ? '????? ??? ????????'
            : '????? ????????';
    final subtitle = !isTenantActive
        ? '?? ????? ?????? ?? ???????. ???? ??????? ?????? ???????.'
        : '???? ????? ???????? ????????? ?? ??????? ???? ???????.';

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceSmMd),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(
          color: scheme.error.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.lock_outline, color: scheme.error, size: 22),
          const SizedBox(width: AppSizes.spaceSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: scheme.onErrorContainer,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onErrorContainer,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// WELCOME HEADER

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({
    required this.fullName,
    required this.tenantName,
  });

  final String fullName;
  final String tenantName;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final now = DateTime.now();

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.spaceMd,
        AppSizes.spaceLg,
        AppSizes.spaceMd,
        AppSizes.spaceMd,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            scheme.primary.withValues(alpha: isDark ? 0.25 : 0.15),
            scheme.primary.withValues(alpha: isDark ? 0.05 : 0.02),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _greeting(now),
            style: TextStyle(
              fontSize: 13,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            fullName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: scheme.onSurface,
            ),
          ),
          if (tenantName.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.store_outlined,
                  size: 14,
                  color: scheme.primary,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    tenantName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _greeting(DateTime now) {
    final hour = now.hour;
    if (hour < 12) return '???? ????? ??';
    if (hour < 17) return '????? ???? ??';
    return '???? ????? ??';
  }
}

// SECTION TITLE

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}