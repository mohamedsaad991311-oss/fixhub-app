// lib/features/reports/presentation/pages/reports_page.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../activity_log/presentation/pages/activity_log_page.dart';
import '../../../settings/data/models/app_settings.dart';
import '../providers/reports_provider.dart';
import '../widgets/expenses_pie_chart.dart';
import '../widgets/period_selector.dart';
import '../widgets/receipts_bar_chart.dart';
import '../widgets/receipts_status_pie_chart.dart';
import '../widgets/revenue_chart.dart';
import '../widgets/summary_cards.dart';
import '../widgets/top_receipts_list.dart';

class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});

  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  final _client = Supabase.instance.client;

  bool _loadingSales = true;
  double _salesRevenue = 0;
  double _salesProfit = 0;
  double _cashCollected = 0;
  double _walletCollected = 0;
  double _instaPayCollected = 0;
  double _creditRemaining = 0;

  @override
  void initState() {
    super.initState();
    _loadSalesAndChannels();
  }

  Future<void> _loadSalesAndChannels() async {
    setState(() => _loadingSales = true);
    try {
      final user = _client.auth.currentUser;
      if (user == null) return;

      final staff = await _client
          .from('staff')
          .select('tenant_id')
          .eq('user_id', user.id)
          .maybeSingle();
      final tenantId = staff?['tenant_id']?.toString();
      if (tenantId == null) return;

      final monthStart = DateTime(DateTime.now().year, DateTime.now().month, 1)
          .toIso8601String();

      final salesRes = await _client
          .from('sales')
          .select()
          .eq('tenant_id', tenantId)
          .gte('created_at', monthStart);

      double rev = 0;
      double prof = 0;
      double cash = 0;
      double wallet = 0;
      double insta = 0;
      double credit = 0;

      for (final raw in (salesRes as List)) {
        final s = raw as Map;
        final total = (s['total_amount'] as num?)?.toDouble() ?? 0;
        final paid = (s['paid_amount'] as num?)?.toDouble() ?? total;
        final cost = (s['total_cost'] as num?)?.toDouble() ?? 0;
        final method = (s['payment_method'] ?? 'cash').toString().toLowerCase();

        rev += total;
        prof += (total - cost);
        if (total - paid > 0) credit += (total - paid);

        if (method.contains('insta')) {
          insta += paid;
        } else if (method.contains('wallet') ||
            method.contains('vodafone') ||
            method.contains('محفظ')) {
          wallet += paid;
        } else {
          cash += paid;
        }
      }

      if (!mounted) return;
      setState(() {
        _salesRevenue = rev;
        _salesProfit = prof;
        _cashCollected = cash;
        _walletCollected = wallet;
        _instaPayCollected = insta;
        _creditRemaining = credit;
        _loadingSales = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingSales = false);
    }
  }

  void _openAuditLog() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ActivityLogPage()),
    );
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      ref.read(reportsProvider.notifier).refresh(),
      _loadSalesAndChannels(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(reportsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.reports),
        centerTitle: false,
        actions: [
          TextButton.icon(
            onPressed: _openAuditLog,
            icon: const Icon(Icons.history_edu_outlined, size: 18),
            label: const Text('سجل المراقبة'),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: l10n.refresh,
            onPressed: state.isLoading ? null : _refreshAll,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        child: _buildBody(context, state),
      ),
    );
  }

  Widget _buildBody(BuildContext context, ReportsState state) {
    final settings =
        ref.watch(appSettingsNotifierProvider).valueOrNull ?? AppSettings.empty;

    if (state.hasError) {
      return _buildError(context);
    }

    if (state.isLoading && state.stats.totalReceipts == 0) {
      return const Center(child: CircularProgressIndicator());
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        final padding = isWide ? AppSizes.spaceLg : AppSizes.spaceMd;

        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(padding),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSizes.maxContentWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildModeBanner(context, settings),
                const SizedBox(height: AppSizes.spaceMd),
                _buildNetProfitAndAuditCard(context, state),
                const SizedBox(height: AppSizes.spaceMd),
                const PeriodSelector(),
                const SizedBox(height: AppSizes.spaceLg),
                if (settings.enableMaintenance) ...[
                  SummaryCards(stats: state.stats),
                  const SizedBox(height: AppSizes.spaceLg),
                  RevenueChart(stats: state.stats),
                  const SizedBox(height: AppSizes.spaceLg),
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: ReceiptsStatusPieChart(stats: state.stats),
                        ),
                        const SizedBox(width: AppSizes.spaceMd),
                        Expanded(
                          child: ReceiptsBarChart(stats: state.stats),
                        ),
                      ],
                    )
                  else
                    Column(
                      children: [
                        ReceiptsStatusPieChart(stats: state.stats),
                        const SizedBox(height: AppSizes.spaceLg),
                        ReceiptsBarChart(stats: state.stats),
                      ],
                    ),
                  const SizedBox(height: AppSizes.spaceLg),
                ],
                ExpensesPieChart(stats: state.stats),
                if (settings.enableMaintenance) ...[
                  const SizedBox(height: AppSizes.spaceLg),
                  TopReceiptsList(stats: state.stats),
                ],
                const SizedBox(height: AppSizes.spaceXl),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNetProfitAndAuditCard(BuildContext context, ReportsState state) {
    final scheme = Theme.of(context).colorScheme;
    final maintNet = state.stats.netProfit;
    final combinedNet = maintNet + _salesProfit;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.analytics_outlined, color: Color(0xFF10B981)),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'ملخص الأرباح الصافية وحركة الخزن والمحافظ',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _openAuditLog,
                  icon: const Icon(Icons.security, size: 16),
                  label: const Text('سجل المراقبة'),
                ),
              ],
            ),
            const Divider(height: 18),
            if (_loadingSales)
              const LinearProgressIndicator()
            else ...[
              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  _kpiChip(
                    'صافي ربح الصيانة',
                    CurrencyFormatter.format(maintNet),
                    Colors.blue,
                  ),
                  _kpiChip(
                    'مبيعات الشهر',
                    CurrencyFormatter.format(_salesRevenue),
                    Colors.teal,
                  ),
                  _kpiChip(
                    'صافي ربح المبيعات',
                    CurrencyFormatter.format(_salesProfit),
                    const Color(0xFF10B981),
                  ),
                  _kpiChip(
                    'صافي الربح الإجمالي',
                    CurrencyFormatter.format(combinedNet),
                    combinedNet >= 0 ? const Color(0xFF059669) : Colors.red,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Wrap(
                  spacing: 16,
                  runSpacing: 6,
                  children: [
                    Text(
                      'كاش الدرج: ${CurrencyFormatter.formatCompact(_cashCollected)}',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'إنستاباي: ${CurrencyFormatter.formatCompact(_instaPayCollected)}',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'محافظ إلكترونية: ${CurrencyFormatter.formatCompact(_walletCollected)}',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    if (_creditRemaining > 0)
                      Text(
                        'آجل عند العملاء: ${CurrencyFormatter.formatCompact(_creditRemaining)}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.orange,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _kpiChip(String title, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeBanner(BuildContext context, AppSettings settings) {
    final scheme = Theme.of(context).colorScheme;
    final String modeTitle;
    final String modeDesc;

    if (settings.enableSales && !settings.enableMaintenance) {
      modeTitle = 'وضع التشغيل: محل مبيعات فقط';
      modeDesc =
          'تم إخفاء تقارير الصيانة تلقائياً والتركيز على المبيعات والمصروفات.';
    } else if (!settings.enableSales && settings.enableMaintenance) {
      modeTitle = 'وضع التشغيل: مركز صيانة فقط';
      modeDesc = 'تعرض هذه الشاشة إيرادات وأرباح الصيانة والمصروفات بالكامل.';
    } else if (settings.includeMaintenanceInProfit) {
      modeTitle = 'وضع التشغيل: مبيعات + صيانة (مدمجين)';
      modeDesc = 'أرباح الصيانة والمبيعات مدمجة في حساب صافي الربح العام.';
    } else {
      modeTitle = 'وضع التشغيل: مبيعات + صيانة (منفصلين)';
      modeDesc = 'تقرير الصيانة مستقل تماماً ولا يُدمج في أرباح المبيعات.';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.account_tree_outlined, color: scheme.primary, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  modeTitle,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.bold),
                ),
                Text(
                  modeDesc,
                  style:
                      TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () => context.push(RouteNames.settings),
            icon: const Icon(Icons.tune, size: 16),
            label: const Text('تغيير الوضع', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: AppSizes.iconXxl,
              color: scheme.error,
            ),
            const SizedBox(height: AppSizes.spaceMd),
            Text(
              l10n.reportsLoadFailed,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSizes.spaceLg),
            FilledButton.icon(
              onPressed: _refreshAll,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}
